import Foundation
import Photos

struct ScanProgress {
    let current: Int
    let total: Int
    let phase: ScanPhase
}

enum ScanPhase: String {
    case fetching = "Fetching photos"
    case detectingScreenshots = "Detecting screenshots"
    case detectingSimilar = "Detecting similar photos"
    case grouping = "Grouping results"
    case saving = "Saving results"
}

@MainActor
class PhotoScanner: ObservableObject {
    
    @Published var progress: ScanProgress?
    @Published var isScanning = false
    @Published var error: Error?
    
    var onProgress: ((Int, Int) -> Void)?
    
    private let photoManager = PhotoManager()
    private let similarityDetector = SimilarityDetector()
    private let screenshotDetector = ScreenshotDetector()
    
    private var scanTask: Task<Void, Never>?
    
    /// Perform a full or incremental scan
    func scan(
        isIncremental: Bool = false,
        threshold: Double = 0.5,
        lastScanDate: Date? = nil
    ) async throws -> ScanResult {
        
        isScanning = true
        error = nil
        
        defer { isScanning = false }
        
        // Phase 1: Fetch photos
        progress = ScanProgress(current: 0, total: 100, phase: .fetching)
        
        var allAssets = try await photoManager.fetchAllPhotos()
        
        // Filter for incremental scan
        if isIncremental, let lastDate = lastScanDate {
            allAssets = allAssets.filter { asset in
                guard let creationDate = asset.creationDate else { return false }
                return creationDate > lastDate
            }
        }
        
        let total = allAssets.count
        guard total > 0 else {
            return createEmptyResult()
        }
        
        // Phase 2: Detect screenshots
        progress = ScanProgress(current: 0, total: total, phase: .detectingScreenshots)
        
        var screenshotRecords: [ScreenshotRecord] = []
        for (index, asset) in allAssets.enumerated() {
            progress = ScanProgress(current: index, total: total, phase: .detectingScreenshots)
            onProgress?(index, total)
            
            let result = screenshotDetector.detectScreenshot(asset)
            if result.isScreenshot {
                let record = ScreenshotRecord()
                record.localIdentifier = asset.localIdentifier
                record.createdAt = asset.creationDate ?? Date()
                record.screenshotType = result.type
                screenshotRecords.append(record)
            }
        }
        
        // Phase 3: Detect similar photos
        progress = ScanProgress(current: 0, total: total, phase: .detectingSimilar)
        
        var photoGroups: [SimilarPhotoGroup] = []
        
        // Process in batches to manage memory
        let batchSize = 100
        let batches = stride(from: 0, to: total, by: batchSize).map {
            Array(allAssets[$0..<min($0 + batchSize, total)])
        }
        
        for batch in batches {
            let groups = try await detectSimilarPhotosInBatch(
                batch,
                threshold: threshold,
                existingAssets: Set(allAssets.prefix(1000).map { $0.localIdentifier })
            )
            photoGroups.append(contentsOf: groups)
        }
        
        // Phase 4: Create result
        progress = ScanProgress(current: total, total: total, phase: .saving)
        
        let result = ScanResult()
        result.totalPhotos = total
        result.totalScreenshots = screenshotRecords.count
        result.similarGroupCount = photoGroups.count
        result.isIncremental = isIncremental
        
        return result
    }
    
    /// Cancel ongoing scan
    func cancel() {
        scanTask?.cancel()
        scanTask = nil
        isScanning = false
    }
    
    // MARK: - Private Helpers
    
    private func detectSimilarPhotosInBatch(
        _ assets: [PHAsset],
        threshold: Double,
        existingAssets: Set<String>
    ) async throws -> [SimilarPhotoGroup] {
        
        // Compute hashes for all assets in batch
        var hashes: [(String, UInt64)] = []
        
        for asset in assets {
            let image = try await photoManager.getThumbnail(for: asset, size: CGSize(width: 256, height: 256))
            guard let cgImage = image.cgImage else { continue }
            
            let hash = await similarityDetector.computePHash(cgImage)
            hashes.append((asset.localIdentifier, hash))
        }
        
        // Find similar pairs
        var similarGroups: [SimilarPhotoGroup] = []
        var processed = Set<String>()
        
        for i in 0..<hashes.count {
            if processed.contains(hashes[i].0) { continue }
            
            var groupIds = [hashes[i].0]
            
            for j in (i + 1)..<hashes.count {
                if processed.contains(hashes[j].0) { continue }
                
                let isSimilar = await similarityDetector.isSimilar(
                    hashes[i].1,
                    hashes[j].1,
                    threshold: Int(threshold * 64)
                )
                
                if isSimilar {
                    groupIds.append(hashes[j].0)
                    processed.insert(hashes[j].0)
                }
            }
            
            if groupIds.count > 1 {
                processed.insert(hashes[i].0)
                
                let group = SimilarPhotoGroup()
                group.photoIds = groupIds
                group.threshold = threshold
                group.representativeId = groupIds.first ?? ""
                similarGroups.append(group)
            }
        }
        
        return similarGroups
    }
    
    private func createEmptyResult() -> ScanResult {
        let result = ScanResult()
        result.totalPhotos = 0
        result.totalScreenshots = 0
        result.similarGroupCount = 0
        return result
    }
}
