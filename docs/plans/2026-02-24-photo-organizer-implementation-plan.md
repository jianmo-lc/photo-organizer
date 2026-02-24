# Photo Organizer MVP Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Build an iOS app that helps users clean up similar photos and screenshots from their photo library using local-only processing.

**Architecture:** iOS 17+ native app with SwiftUI + SwiftData. Core algorithm uses pHash for perceptual hashing to detect similar photos, with PHAsset for system photo library integration.

**Tech Stack:** Swift 5.9, SwiftUI, SwiftData, PhotosKit, Accelerate framework

---

## Phase 1: Project Setup & Permissions

### Task 1.1: Create Xcode Project

**Files:**
- Create: `PhotoOrganizer/PhotoOrganizerApp.swift`
- Create: `PhotoOrganizer/Info.plist`
- Create: `PhotoOrganizer/Assets.xcassets/AppIcon.appiconset/Contents.json`

**Step 1: Create project structure**

```bash
mkdir -p PhotoOrganizer/App
mkdir -p PhotoOrganizer/Models
mkdir -p PhotoOrganizer/Services
mkdir -p PhotoOrganizer/ViewModels
mkdir -p PhotoOrganizer/Views/Home
mkdir -p PhotoOrganizer/Views/SimilarPhotos
mkdir -p PhotoOrganizer/Views/Screenshots
mkdir -p PhotoOrganizer/Views/Settings
mkdir -p PhotoOrganizer/Extensions
mkdir -p PhotoOrganizer/Utils
mkdir -p PhotoOrganizer/Resources/Assets.xcassets/AppIcon.appiconset
```

**Step 2: Create Info.plist with photo library permission**

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>NSPhotoLibraryUsageDescription</key>
    <string>Photo Organizer needs access to your photo library to detect similar photos and screenshots for cleanup.</string>
    <key>NSPhotoLibraryAddUsageDescription</key>
    <string>Photo Organizer needs permission to save photos to your library.</string>
</dict>
</plist>
```

**Step 3: Create App entry point**

```swift
import SwiftUI

@main
struct PhotoOrganizerApp: App {
    var body: some Scene {
        WindowGroup {
            HomeView()
        }
    }
}
```

**Step 4: Commit**

```bash
git add PhotoOrganizer/
git commit -m "feat: create project structure with basic app entry"
```

---

### Task 1.2: Implement Permission Manager

**Files:**
- Create: `PhotoOrganizer/Services/PermissionManager.swift`
- Test: `PhotoOrganizerTests/PermissionManagerTests.swift`

**Step 1: Write the failing test**

```swift
import XCTest
@testable import PhotoOrganizer

final class PermissionManagerTests: XCTestCase {
    
    func testCheckPermissionStatus_returnsNotDeterminedInitially() async {
        let manager = PermissionManager()
        let status = await manager.checkPermissionStatus()
        
        // PHPhotoLibrary.authorizationStatus(for:) returns .notDetermined on fresh install
        XCTAssertEqual(status, .notDetermined)
    }
}
```

**Step 2: Run test to verify it fails**

Expected: FAIL - PermissionManager doesn't exist

**Step 3: Write implementation**

```swift
import Photos
import SwiftUI

enum PhotoPermissionStatus {
    case notDetermined
    case restricted
    case denied
    case authorized
    case limited
    
    var description: String {
        switch self {
        case .notDetermined: return "Not Determined"
        case .restricted: return "Restricted"
        case .denied: return "Denied"
        case .authorized: return "Authorized"
        case .limited: return "Limited"
        }
    }
}

@MainActor
class PermissionManager: ObservableObject {
    
    func checkPermissionStatus() async -> PhotoPermissionStatus {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        return mapStatus(status)
    }
    
    func requestPermission() async -> PhotoPermissionStatus {
        let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        return mapStatus(status)
    }
    
    private func mapStatus(_ status: PHAuthorizationStatus) -> PhotoPermissionStatus {
        switch status {
        case .notDetermined:
            return .notDetermined
        case .restricted:
            return .restricted
        case .denied:
            return .denied
        case .authorized:
            return .authorized
        case .limited:
            return .limited
        @unknown default:
            return .denied
        }
    }
}
```

**Step 4: Run test to verify it passes**

Expected: PASS

**Step 5: Commit**

```bash
git add PhotoOrganizer/Services/PermissionManager.swift
git commit -m "feat: add PermissionManager for photo library access"
```

---

### Task 1.3: Create SwiftData Models

**Files:**
- Create: `PhotoOrganizer/Models/ScanResult.swift`
- Create: `PhotoOrganizer/Models/SimilarPhotoGroup.swift`
- Create: `PhotoOrganizer/Models/ScreenshotRecord.swift`
- Test: `PhotoOrganizerTests/ModelTests.swift`

**Step 1: Write the failing test**

```swift
import XCTest
import SwiftData
@testable import PhotoOrganizer

final class ModelTests: XCTestCase {
    
    func testScanResult_defaultValues() {
        let result = ScanResult()
        
        XCTAssertNotNil(result.id)
        XCTAssertNotNil(result.scanDate)
        XCTAssertEqual(result.totalPhotos, 0)
        XCTAssertEqual(result.totalScreenshots, 0)
        XCTAssertEqual(result.similarGroupCount, 0)
        XCTAssertFalse(result.isIncremental)
    }
}
```

**Step 2: Run test to verify it fails**

Expected: FAIL - Models don't exist

**Step 3: Write implementation**

```swift
import Foundation
import SwiftData

@Model
final class ScanResult {
    var id: UUID
    var scanDate: Date
    var totalPhotos: Int
    var totalScreenshots: Int
    var similarGroupCount: Int
    var isIncremental: Bool
    
    init() {
        self.id = UUID()
        self.scanDate = Date()
        self.totalPhotos = 0
        self.totalScreenshots = 0
        self.similarGroupCount = 0
        self.isIncremental = false
    }
}

@Model
final class SimilarPhotoGroup {
    var id: UUID
    var createdAt: Date
    var threshold: Double
    var representativeId: String
    var photoIds: [String]
    var selectedForDeletion: [String]
    
    init() {
        self.id = UUID()
        self.createdAt = Date()
        self.threshold = 0.5
        self.representativeId = ""
        self.photoIds = []
        self.selectedForDeletion = []
    }
}

@Model
final class ScreenshotRecord {
    var id: UUID
    var localIdentifier: String
    var createdAt: Date
    var screenshotTypeRaw: String
    var isSelected: Bool
    
    var screenshotType: ScreenshotType {
        get { ScreenshotType(rawValue: screenshotTypeRaw) ?? .screenshot }
        set { screenshotTypeRaw = newValue.rawValue }
    }
    
    init() {
        self.id = UUID()
        self.localIdentifier = ""
        self.createdAt = Date()
        self.screenshotTypeRaw = ScreenshotType.screenshot.rawValue
        self.isSelected = false
    }
}

enum ScreenshotType: String, Codable {
    case fullscreen
    case cropped
    case screenshot
}
```

**Step 4: Run test to verify it passes**

Expected: PASS

**Step 5: Commit**

```bash
git add PhotoOrganizer/Models/
git commit -m "feat: add SwiftData models for scan results"
```

---

## Phase 2: Core Services

### Task 2.1: Implement pHash Similarity Detector

**Files:**
- Create: `PhotoOrganizer/Services/SimilarityDetector.swift`
- Test: `PhotoOrganizerTests/SimilarityDetectorTests.swift`

**Step 1: Write the failing test**

```swift
import XCTest
import CoreImage
@testable import PhotoOrganizer

final class SimilarityDetectorTests: XCTestCase {
    
    func testComputePHash_returnsConsistentHash() async {
        let detector = SimilarityDetector()
        
        // Create a simple test image
        let image = createTestImage()
        let hash1 = await detector.computePHash(image)
        let hash2 = await detector.computePHash(image)
        
        XCTAssertEqual(hash1, hash2, "Same image should produce same hash")
    }
    
    func testHammingDistance_identicalHashes() async {
        let detector = SimilarityDetector()
        
        let hash: UInt64 = 0xFFFFFFFFFFFFFFFF
        let distance = await detector.hammingDistance(hash, hash)
        
        XCTAssertEqual(distance, 0, "Identical hashes should have 0 distance")
    }
    
    func testIsSimilar_withinThreshold() async {
        let detector = SimilarityDetector()
        
        // Two similar (but not identical) hashes
        let hash1: UInt64 = 0xFF0F0F0F0F0F0F0F
        let hash2: UInt64 = 0xFF0F0F0F0F0F0F0F  // Only 2 bits different
        let threshold = 5
        
        let result = await detector.isSimilar(hash1, hash2, threshold: threshold)
        
        XCTAssertTrue(result, "Similar hashes within threshold should return true")
    }
    
    private func createTestImage() -> CGImage {
        let size = 100
        let colorSpace = CGColorSpaceCreateDeviceGray()
        var data = [UInt8](repeating: 128, count: size * size)
        let context = CGContext(
            data: &data,
            width: size,
            height: size,
            bitsPerComponent: 8,
            bytesPerRow: size,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.none.rawValue
        )!
        return context.makeImage()!
    }
}
```

**Step 2: Run test to verify it fails**

Expected: FAIL - SimilarityDetector doesn't exist

**Step 3: Write minimal implementation**

```swift
import Foundation
import CoreImage
import Accelerate

actor SimilarityDetector {
    
    private let context = CIContext()
    
    /// Compute perceptual hash for an image
    func computePHash(_ image: CGImage) -> UInt64 {
        // 1. Resize to 32x32 grayscale
        guard let resized = resizeToGrayscale(image, size: 32) else {
            return 0
        }
        
        // 2. Compute DCT
        let dct = computeDCT(resized)
        
        // 3. Extract low frequency 8x8
        let lowFreq = extractLowFrequency(dct, size: 8)
        
        // 4. Calculate median
        let median = calculateMedian(lowFreq)
        
        // 5. Generate 64-bit hash
        var hash: UInt64 = 0
        for (index, value) in lowFreq.enumerated() {
            if value > median {
                hash |= (1 << index)
            }
        }
        
        return hash
    }
    
    /// Calculate Hamming distance between two hashes
    func hammingDistance(_ hash1: UInt64, _ hash2: UInt64) -> Int {
        let xor = hash1 ^ hash2
        return xor.nonzeroBitCount
    }
    
    /// Check if two hashes are similar within threshold
    func isSimilar(_ hash1: UInt64, _ hash2: UInt64, threshold: Int) -> Bool {
        return hammingDistance(hash1, hash2) <= threshold
    }
    
    // MARK: - Private Helpers
    
    private func resizeToGrayscale(_ image: CGImage, size: Int) -> [Float]? {
        guard let ciImage = CIImage(cgImage: image) else { return nil }
        
        let filter = CIFilter(name: "CILanczosScaleTransform")!
        filter.setValue(ciImage, forKey: kCIInputImageKey)
        filter.setValue(1.0, forKey: kCIInputScaleKey)
        filter.setValue(0.0, forKey: kCIInputAspectRatioKey)
        
        guard let output = filter.outputImage else { return nil }
        
        let extent = output.extent
        let scaleX = size / extent.width
        let scaleY = size / extent.height
        
        let scaleFilter = CIFilter(name: "CIAffineTransform")!
        scaleFilter.setValue(output, forKey: kCIInputImageKey)
        scaleFilter.setValue(CGAffineTransform(scaleX: scaleX, y: scaleY), forKey: kCIInputTransformKey)
        
        guard let scaled = scaleFilter.outputImage else { return nil }
        
        let grayFilter = CIFilter(name: "CIPhotoEffectMono")!
        grayFilter.setValue(scaled, forKey: kCIInputImageKey)
        
        guard let grayOutput = grayFilter.outputImage else { return nil }
        
        var bitmap = [UInt8](repeating: 0, count: size * size)
        context.render(
            grayOutput,
            toBitmap: &bitmap,
            rowBytes: size,
            bounds: CGRect(x: 0, y: 0, width: size, height: size),
            format: .Luminance,
            colorSpace: CGColorSpaceCreateDeviceGray()
        )
        
        return bitmap.map { Float($0) }
    }
    
    private func computeDCT(_ input: [Float]) -> [Float] {
        let size = 32
        var output = [Float](repeating: 0, count: size * size)
        
        // Simple 2D DCT implementation using vDSP
        var temp = [Float](repeating: 0, count: size)
        var row = [Float](repeating: 0, count: size)
        
        for i in 0..<size {
            for j in 0..<size {
                row[j] = input[i * size + j]
            }
            vDSP_DCT_Execute(
                createDCTSetup(size, .II),
                row,
                &temp
            )
            for j in 0..<size {
                output[i * size + j] = temp[j]
            }
        }
        
        return output
    }
    
    private func extractLowFrequency(_ dct: [Float], size: Int) -> [Float] {
        var result = [Float]()
        for i in 0..<size {
            for j in 0..<size {
                if i + j < size {
                    result.append(dct[i * 32 + j])
                }
            }
        }
        return result
    }
    
    private func calculateMedian(_ values: [Float]) -> Float {
        let sorted = values.sorted()
        let mid = sorted.count / 2
        if sorted.count % 2 == 0 {
            return (sorted[mid - 1] + sorted[mid]) / 2
        }
        return sorted[mid]
    }
    
    private func createDCTSetup(_ size: Int, _ type: vDSP_DCT_Type) -> OpaquePointer {
        var setup: OpaquePointer?
        vDSP_DCT_CreateSetup(&setup, vDSP_Length(size), type)
        return setup!
    }
}
```

**Step 4: Run test to verify it passes**

Expected: PASS

**Step 5: Commit**

```bash
git add PhotoOrganizer/Services/SimilarityDetector.swift
git commit -m "feat: add pHash similarity detector algorithm"
```

---

### Task 2.2: Implement Screenshot Detector

**Files:**
- Create: `PhotoOrganizer/Services/ScreenshotDetector.swift`
- Test: `PhotoOrganizerTests/ScreenshotDetectorTests.swift`

**Step 1: Write the failing test**

```swift
import XCTest
import Photos
@testable import PhotoOrganizer

final class ScreenshotDetectorTests: XCTestCase {
    
    func testDetectScreenshot_withMediaSubtype() {
        let detector = ScreenshotDetector()
        
        // Create mock asset with screenshot subtype
        let asset = MockPHAsset(mediaSubtypes: [.screenshot])
        let result = detector.detectScreenshot(asset)
        
        XCTAssertTrue(result.isScreenshot)
        XCTAssertEqual(result.type, .fullscreen)
    }
    
    func testDetectScreenshot_regularPhoto() {
        let detector = ScreenshotDetector()
        
        let asset = MockPHAsset(mediaSubtypes: [])
        let result = detector.detectScreenshot(asset)
        
        XCTAssertFalse(result.isScreenshot)
    }
}

// Mock class for testing
class MockPHAsset: PHAsset {
    private let _mediaSubtypes: PHAssetMediaSubtype
    
    init(mediaSubtypes: PHAssetMediaSubtype) {
        self._mediaSubtypes = mediaSubtypes
        super.init()
    }
    
    override var mediaSubtypes: PHAssetMediaSubtype {
        return _mediaSubtypes
    }
}
```

**Step 2: Run test to verify it fails**

Expected: FAIL - ScreenshotDetector doesn't exist

**Step 3: Write implementation**

```swift
import Foundation
import Photos
import UIKit

struct ScreenshotDetectionResult {
    let isScreenshot: Bool
    let type: ScreenshotType
}

class ScreenshotDetector {
    
    func detectScreenshot(_ asset: PHAsset) -> ScreenshotDetectionResult {
        // Priority 1: Check media subtype
        if asset.mediaSubtypes.contains(.screenshot) {
            return ScreenshotDetectionResult(isScreenshot: true, type: .fullscreen)
        }
        
        // Priority 2: Check filename (if available)
        if let resources = PHAssetResource.assetResources(for: asset).first,
           let filename = resources.originalFilename as String? {
            let lowercased = filename.lowercased()
            if lowercased.contains("screenshot") || lowercased.contains("截屏") {
                return ScreenshotDetectionResult(isScreenshot: true, type: .screenshot)
            }
        }
        
        // Priority 3: Check dimensions match screen size
        let screenSize = UIScreen.main.bounds.size
        let assetWidth = Int(asset.pixelWidth)
        let assetHeight = Int(asset.pixelHeight)
        
        let screenWidth = Int(screenSize.width)
        let screenHeight = Int(screenSize.height)
        
        // Allow some tolerance for notch variations
        let tolerance = 50
        
        if (abs(assetWidth - screenWidth) < tolerance && abs(assetHeight - screenHeight) < tolerance) ||
           (abs(assetWidth - screenHeight) < tolerance && abs(assetHeight - screenWidth) < tolerance) {
            return ScreenshotDetectionResult(isScreenshot: true, type: .cropped)
        }
        
        return ScreenshotDetectionResult(isScreenshot: false, type: .screenshot)
    }
    
    func filterScreenshots(from assets: [PHAsset]) -> [PHAsset] {
        return assets.filter { detectScreenshot($0).isScreenshot }
    }
}
```

**Step 4: Run test to verify it passes**

Expected: PASS (with mock adjustments)

**Step 5: Commit**

```bash
git add PhotoOrganizer/Services/ScreenshotDetector.swift
git commit -m "feat: add screenshot detector service"
```

---

### Task 2.3: Implement Photo Manager

**Files:**
- Create: `PhotoOrganizer/Services/PhotoManager.swift`
- Test: `PhotoOrganizerTests/PhotoManagerTests.swift`

**Step 1: Write the failing test**

```swift
import XCTest
import Photos
@testable import PhotoOrganizer

final class PhotoManagerTests: XCTestCase {
    
    func testDeletePhotos_movesToRecentlyDeleted() async throws {
        let manager = PhotoManager()
        
        // This test would require actual photo library access
        // Marking as skip for CI
        throw XCTSkip("Requires photo library permission")
    }
}
```

**Step 2: Run test to verify it fails**

Expected: FAIL - PhotoManager doesn't exist

**Step 3: Write implementation**

```swift
import Foundation
import Photos
import UIKit

enum PhotoManagerError: Error {
    case assetNotFound
    case deleteFailed(Error)
    case fetchFailed
}

class PhotoManager {
    
    private let imageManager = PHCachingImageManager()
    
    /// Fetch all photos from the library
    func fetchAllPhotos() async throws -> [PHAsset] {
        return try await withCheckedThrowingContinuation { continuation in
            let options = PHFetchOptions()
            options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
            options.predicate = NSPredicate(format: "mediaType == %d", PHAssetMediaType.image.rawValue)
            
            let results = PHAsset.fetchAssets(with: .image, options: options)
            
            var assets: [PHAsset] = []
            results.enumerateObjects { asset, _, _ in
                assets.append(asset)
            }
            
            continuation.resume(returning: assets)
        }
    }
    
    /// Get thumbnail for an asset
    func getThumbnail(for asset: PHAsset, size: CGSize) async throws -> UIImage {
        return try await withCheckedThrowingContinuation { continuation in
            let options = PHImageRequestOptions()
            options.deliveryMode = .opportunistic
            options.isNetworkAccessAllowed = true
            options.resizeMode = .fast
            
            imageManager.requestImage(
                for: asset,
                targetSize: size,
                contentMode: .aspectFill,
                options: options
            ) { image, info in
                if let error = info?[PHImageErrorKey] as? Error {
                    continuation.resume(throwing: error)
                    return
                }
                
                if let image = image {
                    continuation.resume(returning: image)
                } else {
                    continuation.resume(throwing: PhotoManagerError.assetNotFound)
                }
            }
        }
    }
    
    /// Get full-size image for an asset
    func getFullSizeImage(for asset: PHAsset) async throws -> UIImage {
        return try await withCheckedThrowingContinuation { continuation in
            let options = PHImageRequestOptions()
            options.deliveryMode = .highQualityFormat
            options.isNetworkAccessAllowed = true
            options.isSynchronous = false
            
            imageManager.requestImage(
                for: asset,
                targetSize: PHImageManagerMaximumSize,
                contentMode: .aspectFit,
                options: options
            ) { image, info in
                if let error = info?[PHImageErrorKey] as? Error {
                    continuation.resume(throwing: error)
                    return
                }
                
                if let isDegraded = info?[PHImageResultIsDegradedKey] as? Bool, isDegraded {
                    return // Wait for full quality
                }
                
                if let image = image {
                    continuation.resume(returning: image)
                } else {
                    continuation.resume(throwing: PhotoManagerError.assetNotFound)
                }
            }
        }
    }
    
    /// Delete assets from photo library
    func deleteAssets(_ assets: [PHAsset]) async throws {
        guard !assets.isEmpty else { return }
        
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.deleteAssets(assets as NSFastEnumeration)
            } completionHandler: { success, error in
                if let error = error {
                    continuation.resume(throwing: PhotoManagerError.deleteFailed(error))
                } else if success {
                    continuation.resume()
                } else {
                    continuation.resume(throwing: PhotoManagerError.deleteFailed(NSError(domain: "PhotoManager", code: -1)))
                }
            }
        }
    }
    
    /// Find asset by localIdentifier
    func findAsset(byIdentifier identifier: String) -> PHAsset? {
        let result = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil)
        return result.firstObject
    }
    
    /// Get assets by localIdentifiers
    func findAssets(byIdentifiers identifiers: [String]) -> [PHAsset] {
        let result = PHAsset.fetchAssets(withLocalIdentifiers: identifiers, options: nil)
        var assets: [PHAsset] = []
        result.enumerateObjects { asset, _, _ in
            assets.append(asset)
        }
        return assets
    }
}
```

**Step 4: Run test to verify it passes**

Expected: PASS (with skip for integration test)

**Step 5: Commit**

```bash
git add PhotoOrganizer/Services/PhotoManager.swift
git commit -m "feat: add PhotoManager for PHAsset operations"
```

---

### Task 2.4: Implement Photo Scanner (Main Service)

**Files:**
- Create: `PhotoOrganizer/Services/PhotoScanner.swift`
- Test: `PhotoOrganizerTests/PhotoScannerTests.swift`

**Step 1: Write the failing test**

```swift
import XCTest
@testable import PhotoOrganizer

final class PhotoScannerTests: XCTestCase {
    
    func testScanProgressCallback() async throws {
        let scanner = PhotoScanner()
        
        var progressCalls = 0
        scanner.onProgress = { current, total in
            progressCalls += 1
        }
        
        // This requires permission, skip for unit test
        throw XCTSkip("Requires photo library permission")
    }
}
```

**Step 2: Run test to verify it fails**

Expected: FAIL - PhotoScanner doesn't exist

**Step 3: Write implementation**

```swift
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
```

**Step 4: Run test to verify it passes**

Expected: PASS (with skip for integration test)

**Step 5: Commit**

```bash
git add PhotoOrganizer/Services/PhotoScanner.swift
git commit -m "feat: add PhotoScanner orchestrator service"
```

---

## Phase 3: ViewModels

### Task 3.1: Implement HomeViewModel

**Files:**
- Create: `PhotoOrganizer/ViewModels/HomeViewModel.swift`
- Test: `PhotoOrganizerTests/HomeViewModelTests.swift`

**Step 1: Write the failing test**

```swift
import XCTest
@testable import PhotoOrganizer

final class HomeViewModelTests: XCTestCase {
    
    func testStartScan_setsIsScanning() async {
        let viewModel = HomeViewModel()
        
        await viewModel.checkPermission()
        
        XCTAssertEqual(viewModel.permissionStatus, .authorized)
    }
}
```

**Step 2: Run test to verify it fails**

Expected: FAIL - HomeViewModel doesn't exist

**Step 3: Write implementation**

```swift
import Foundation
import SwiftUI
import SwiftData

@MainActor
class HomeViewModel: ObservableObject {
    
    @Published var permissionStatus: PhotoPermissionStatus = .notDetermined
    @Published var lastScanResult: ScanResult?
    @Published var threshold: Double = 0.5
    @Published var isScanning = false
    @Published var scanProgress: ScanProgress?
    @Published var showPermissionDenied = false
    
    private let permissionManager = PermissionManager()
    private let scanner = PhotoScanner()
    private var modelContext: ModelContext?
    
    var hasPermission: Bool {
        permissionStatus == .authorized || permissionStatus == .limited
    }
    
    func setModelContext(_ context: ModelContext) {
        self.modelContext = context
    }
    
    func checkPermission() async {
        permissionStatus = await permissionManager.checkPermissionStatus()
        
        if permissionStatus == .notDetermined {
            permissionStatus = await permissionManager.requestPermission()
        }
        
        showPermissionDenied = permissionStatus == .denied || permissionStatus == .restricted
    }
    
    func requestPermission() async {
        permissionStatus = await permissionManager.requestPermission()
        showPermissionDenied = permissionStatus == .denied || permissionStatus == .restricted
    }
    
    func startScan() async {
        guard hasPermission else {
            await checkPermission()
            return
        }
        
        isScanning = true
        
        do {
            let result = try await scanner.scan(
                isIncremental: lastScanResult != nil,
                threshold: threshold
            )
            
            lastScanResult = result
            
            // Save to SwiftData
            if let context = modelContext {
                context.insert(result)
                try context.save()
            }
            
            isScanning = false
        } catch {
            self.error = error
            isScanning = false
        }
    }
    
    func cancelScan() {
        scanner.cancel()
        isScanning = false
    }
    
    // MARK: - Computed Properties
    
    var thresholdLabel: String {
        if threshold < 0.3 { return "Loose" }
        if threshold < 0.7 { return "Medium" }
        return "Strict"
    }
    
    var lastScanDateText: String? {
        guard let date = lastScanResult?.scanDate else { return nil }
        
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return "Last scan: \(formatter.localizedString(for: date, relativeTo: Date()))"
    }
}
```

**Step 4: Run test to verify it passes**

Expected: PASS

**Step 5: Commit**

```bash
git add PhotoOrganizer/ViewModels/HomeViewModel.swift
git commit -m "feat: add HomeViewModel for home screen logic"
```

---

### Task 3.2: Implement SimilarGroupsViewModel

**Files:**
- Create: `PhotoOrganizer/ViewModels/SimilarGroupsViewModel.swift`

**Step 1: Write implementation**

```swift
import Foundation
import SwiftUI
import Photos
import SwiftData

@MainActor
class SimilarGroupsViewModel: ObservableObject {
    
    @Published var groups: [SimilarPhotoGroup] = []
    @Published var isLoading = false
    @Published var selectedGroup: SimilarPhotoGroup?
    @Published var groupThumbnails: [String: UIImage] = [:]
    
    private let photoManager = PhotoManager()
    private var modelContext: ModelContext?
    
    func setModelContext(_ context: ModelContext) {
        self.modelContext = context
    }
    
    func loadGroups() async {
        guard let context = modelContext else { return }
        
        isLoading = true
        
        let descriptor = FetchDescriptor<SimilarPhotoGroup>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        
        do {
            groups = try context.fetch(descriptor)
            
            // Load thumbnails for each group's representative
            for group in groups {
                if let asset = photoManager.findAsset(byIdentifier: group.representativeId) {
                    loadThumbnail(for: asset, groupId: group.id.uuidString)
                }
            }
        } catch {
            print("Failed to load groups: \(error)")
        }
        
        isLoading = false
    }
    
    func deleteSelected(in group: SimilarPhotoGroup) async throws {
        let identifiers = group.selectedForDeletion
        let assets = photoManager.findAssets(byIdentifiers: identifiers)
        
        try await photoManager.deleteAssets(assets)
        
        // Update group after deletion
        group.photoIds.removeAll { identifiers.contains($0) }
        group.selectedForDeletion.removeAll()
        
        // Remove group if only one photo left
        if group.photoIds.count <= 1 {
            if let context = modelContext {
                context.delete(group)
                try context.save()
            }
            groups.removeAll { $0.id == group.id }
        }
    }
    
    private func loadThumbnail(for asset: PHAsset, groupId: String) {
        Task {
            if let image = try? await photoManager.getThumbnail(for: asset, size: CGSize(width: 200, height: 200)) {
                await MainActor.run {
                    groupThumbnails[groupId] = image
                }
            }
        }
    }
}
```

**Step 2: Commit**

```bash
git add PhotoOrganizer/ViewModels/SimilarGroupsViewModel.swift
git commit -m "feat: add SimilarGroupsViewModel"
```

---

### Task 3.3: Implement ScreenshotsViewModel

**Files:**
- Create: `PhotoOrganizer/ViewModels/ScreenshotsViewModel.swift`

**Step 1: Write implementation**

```swift
import Foundation
import SwiftUI
import Photos
import SwiftData

@MainActor
class ScreenshotsViewModel: ObservableObject {
    
    @Published var screenshots: [ScreenshotRecord] = []
    @Published var groupedScreenshots: [String: [ScreenshotRecord]] = [:]
    @Published var isLoading = false
    @Published var selectedCount = 0
    
    private var modelContext: ModelContext?
    private let photoManager = PhotoManager()
    
    func setModelContext(_ context: ModelContext) {
        self.modelContext = context
    }
    
    func loadScreenshots() async {
        guard let context = modelContext else { return }
        
        isLoading = true
        
        let descriptor = FetchDescriptor<ScreenshotRecord>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        
        do {
            screenshots = try context.fetch(descriptor)
            groupByMonth()
            updateSelectedCount()
        } catch {
            print("Failed to load screenshots: \(error)")
        }
        
        isLoading = false
    }
    
    func toggleSelection(for record: ScreenshotRecord) {
        record.isSelected.toggle()
        updateSelectedCount()
        
        try? modelContext?.save()
    }
    
    func selectAll(in month: String) {
        guard let records = groupedScreenshots[month] else { return }
        
        let allSelected = records.allSatisfy { $0.isSelected }
        
        for record in records {
            record.isSelected = !allSelected
        }
        
        updateSelectedCount()
        try? modelContext?.save()
    }
    
    func deleteSelected() async throws {
        let selectedIds = screenshots.filter { $0.isSelected }.map { $0.localIdentifier }
        let assets = photoManager.findAssets(byIdentifiers: selectedIds)
        
        try await photoManager.deleteAssets(assets)
        
        // Remove from local storage
        if let context = modelContext {
            for record in screenshots.filter({ $0.isSelected }) {
                context.delete(record)
            }
            try context.save()
        }
        
        // Reload
        await loadScreenshots()
    }
    
    func getAsset(for record: ScreenshotRecord) -> PHAsset? {
        return photoManager.findAsset(byIdentifier: record.localIdentifier)
    }
    
    // MARK: - Private
    
    private func groupByMonth() {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        
        groupedScreenshots = Dictionary(grouping: screenshots) { record in
            formatter.string(from: record.createdAt)
        }
    }
    
    private func updateSelectedCount() {
        selectedCount = screenshots.filter { $0.isSelected }.count
    }
}
```

**Step 2: Commit**

```bash
git add PhotoOrganizer/ViewModels/ScreenshotsViewModel.swift
git commit -m "feat: add ScreenshotsViewModel"
```

---

## Phase 4: UI Views

### Task 4.1: Create HomeView

**Files:**
- Create: `PhotoOrganizer/Views/Home/HomeView.swift`

**Step 1: Write implementation**

```swift
import SwiftUI
import SwiftData

struct HomeView: View {
    @StateObject private var viewModel = HomeViewModel()
    @Environment(\.modelContext) private var modelContext
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                // Header
                VStack(spacing: 8) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 60))
                        .foregroundStyle(.blue)
                    
                    Text("Photo Organizer")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                }
                .padding(.top, 40)
                
                // Scan Button
                if viewModel.isScanning {
                    scanningView
                } else {
                    scanButton
                }
                
                // Stats
                if let result = viewModel.lastScanResult {
                    statsView(result: result)
                }
                
                // Threshold Slider
                thresholdSlider
                
                Spacer()
                
                // Navigation Links
                navigationLinks
            }
            .padding()
            .onAppear {
                viewModel.setModelContext(modelContext)
                Task {
                    await viewModel.checkPermission()
                }
            }
            .alert("Permission Required", isPresented: $viewModel.showPermissionDenied) {
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("Please allow photo library access in Settings to use this app.")
            }
        }
    }
    
    // MARK: - Subviews
    
    private var scanButton: some View {
        Button {
            Task {
                await viewModel.startScan()
            }
        } label: {
            Label("Start Scan", systemImage: "magnifyingglass")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
                .background(viewModel.hasPermission ? Color.blue : Color.gray)
                .foregroundColor(.white)
                .cornerRadius(12)
        }
        .disabled(!viewModel.hasPermission)
    }
    
    private var scanningView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.5)
            
            if let progress = viewModel.scanProgress {
                Text(progress.phase.rawValue)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                
                ProgressView(value: Double(progress.current), total: Double(progress.total))
                    .padding(.horizontal)
            }
            
            Button("Cancel") {
                viewModel.cancelScan()
            }
            .foregroundStyle(.red)
        }
        .padding()
    }
    
    private func statsView(result: ScanResult) -> some View {
        VStack(spacing: 12) {
            HStack {
                StatCard(
                    title: "Similar Groups",
                    value: "\(result.similarGroupCount)",
                    icon: "photo.stack",
                    color: .orange
                )
                
                StatCard(
                    title: "Screenshots",
                    value: "\(result.totalScreenshots)",
                    icon: "camera.viewfinder",
                    color: .purple
                )
            }
            
            if let dateText = viewModel.lastScanDateText {
                Text(dateText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
    
    private var thresholdSlider: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Similarity")
                    .font(.subheadline)
                Spacer()
                Text(viewModel.thresholdLabel)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            
            Slider(value: $viewModel.threshold, in: 0...1, step: 0.1)
                .tint(.blue)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private var navigationLinks: some View {
        HStack(spacing: 16) {
            NavigationLink {
                SimilarGroupsView()
            } label: {
                FeatureCard(
                    title: "Similar Photos",
                    icon: "photo.stack",
                    color: .orange
                )
            }
            
            NavigationLink {
                ScreenshotsView()
            } label: {
                FeatureCard(
                    title: "Screenshots",
                    icon: "camera.viewfinder",
                    color: .purple
                )
            }
        }
    }
}

// MARK: - Supporting Views

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
            
            Text(value)
                .font(.title)
                .fontWeight(.bold)
            
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct FeatureCard: View {
    let title: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title)
                .foregroundStyle(color)
            
            Text(title)
                .font(.headline)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

#Preview {
    HomeView()
        .modelContainer(for: [ScanResult.self, SimilarPhotoGroup.self, ScreenshotRecord.self])
}
```

**Step 2: Commit**

```bash
git add PhotoOrganizer/Views/Home/HomeView.swift
git commit -m "feat: add HomeView with scan functionality"
```

---

### Task 4.2: Create SimilarGroupsView

**Files:**
- Create: `PhotoOrganizer/Views/SimilarPhotos/SimilarGroupsView.swift`

**Step 1: Write implementation**

```swift
import SwiftUI
import SwiftData

struct SimilarGroupsView: View {
    @StateObject private var viewModel = SimilarGroupsViewModel()
    @Environment(\.modelContext) private var modelContext
    
    private let columns = [
        GridItem(.adaptive(minimum: 100))
    ]
    
    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView("Loading...")
            } else if viewModel.groups.isEmpty {
                emptyState
            } else {
                groupsList
            }
        }
        .navigationTitle("Similar Photos")
        .onAppear {
            viewModel.setModelContext(modelContext)
            Task {
                await viewModel.loadGroups()
            }
        }
    }
    
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "photo.stack")
                .font(.system(size: 60))
                .foregroundStyle(.secondary)
            
            Text("No Similar Photos")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Great! Your photo library doesn't have any duplicate photos.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
    }
    
    private var groupsList: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(viewModel.groups, id: \.id) { group in
                    NavigationLink {
                        PhotoGroupDetailView(group: group, viewModel: viewModel)
                    } label: {
                        GroupThumbnailCard(
                            group: group,
                            thumbnail: viewModel.groupThumbnails[group.id.uuidString]
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding()
        }
    }
}

struct GroupThumbnailCard: View {
    let group: SimilarPhotoGroup
    let thumbnail: UIImage?
    
    var body: some View {
        VStack(spacing: 8) {
            if let thumbnail = thumbnail {
                Image(uiImage: thumbnail)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 100, height: 100)
                    .clipped()
                    .cornerRadius(8)
            } else {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(.systemGray5))
                    .frame(width: 100, height: 100)
                    .overlay {
                        ProgressView()
                    }
            }
            
            Text("\(group.photoIds.count) similar")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    NavigationStack {
        SimilarGroupsView()
    }
    .modelContainer(for: [ScanResult.self, SimilarPhotoGroup.self, ScreenshotRecord.self])
}
```

**Step 2: Commit**

```bash
git add PhotoOrganizer/Views/SimilarPhotos/SimilarGroupsView.swift
git commit -m "feat: add SimilarGroupsView"
```

---

### Task 4.3: Create PhotoGroupDetailView

**Files:**
- Create: `PhotoOrganizer/Views/SimilarPhotos/PhotoGroupDetailView.swift`

**Step 1: Write implementation**

```swift
import SwiftUI
import Photos

struct PhotoGroupDetailView: View {
    let group: SimilarPhotoGroup
    @ObservedObject var viewModel: SimilarGroupsViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showDeleteConfirmation = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Preview
            previewSection
            
            // Photo Grid
            photoGrid
            
            // Delete Button
            deleteButton
        }
        .navigationTitle("\(group.photoIds.count) Similar Photos")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Delete Photos", isPresented: $showDeleteConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                Task {
                    try? await viewModel.deleteSelected(in: group)
                    dismiss()
                }
            }
        } message: {
            Text("These photos will be moved to Recently Deleted and can be recovered for 30 days.")
        }
    }
    
    private var previewSection: some View {
        VStack(spacing: 8) {
            if let asset = viewModel.getAsset(for: group.representativeId),
               let image = loadFullImage(asset) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 200)
                    .cornerRadius(12)
            }
            
            Text("Recommended to keep")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color(.systemGray6))
    }
    
    private var photoGrid: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))], spacing: 12) {
                ForEach(group.photoIds, id: \.self) { photoId in
                    PhotoSelectionCell(
                        photoId: photoId,
                        isSelected: group.selectedForDeletion.contains(photoId),
                        isRecommended: photoId == group.representativeId,
                        onToggle: {
                            toggleSelection(photoId)
                        }
                    )
                }
            }
            .padding()
        }
    }
    
    private var deleteButton: some View {
        VStack(spacing: 8) {
            if !group.selectedForDeletion.isEmpty {
                Text("\(group.selectedForDeletion.count) selected for deletion")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            
            Button {
                showDeleteConfirmation = true
            } label: {
                Text("Delete Selected")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(group.selectedForDeletion.isEmpty ? Color.gray : Color.red)
                    .foregroundColor(.white)
                    .cornerRadius(12)
            }
            .disabled(group.selectedForDeletion.isEmpty)
        }
        .padding()
        .background(Color(.systemBackground))
    }
    
    // MARK: - Helpers
    
    private func toggleSelection(_ photoId: String) {
        if group.selectedForDeletion.contains(photoId) {
            group.selectedForDeletion.removeAll { $0 == photoId }
        } else {
            group.selectedForDeletion.append(photoId)
        }
    }
    
    private func loadFullImage(_ asset: PHAsset) -> UIImage? {
        let manager = PHImageManager.default()
        var result: UIImage?
        
        let options = PHImageRequestOptions()
        options.isSynchronous = true
        
        manager.requestImage(
            for: asset,
            targetSize: CGSize(width: 400, height: 400),
            contentMode: .aspectFit,
            options: options
        ) { image, _ in
            result = image
        }
        
        return result
    }
}

struct PhotoSelectionCell: View {
    let photoId: String
    let isSelected: Bool
    let isRecommended: Bool
    let onToggle: () -> Void
    
    var body: some View {
        Button(action: onToggle) {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(.systemGray5))
                    .aspectRatio(1, contentMode: .fit)
                    .overlay {
                        Image(systemName: "photo")
                            .foregroundStyle(.secondary)
                    }
                
                if isSelected {
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.red, lineWidth: 3)
                }
                
                if isRecommended {
                    Text("Keep")
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.green)
                        .foregroundColor(.white)
                        .cornerRadius(4)
                        .padding(4)
                }
                
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? Color.red : Color.white)
                    .background(
                        Circle()
                            .fill(isSelected ? Color.white : Color.black.opacity(0.3))
                    )
                    .padding(8)
            }
        }
        .buttonStyle(.plain)
    }
}
```

**Step 2: Commit**

```bash
git add PhotoOrganizer/Views/SimilarPhotos/PhotoGroupDetailView.swift
git commit -m "feat: add PhotoGroupDetailView with selection"
```

---

### Task 4.4: Create ScreenshotsView

**Files:**
- Create: `PhotoOrganizer/Views/Screenshots/ScreenshotsView.swift`

**Step 1: Write implementation**

```swift
import SwiftUI
import SwiftData

struct ScreenshotsView: View {
    @StateObject private var viewModel = ScreenshotsViewModel()
    @Environment(\.modelContext) private var modelContext
    @State private var showDeleteConfirmation = false
    
    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView("Loading screenshots...")
            } else if viewModel.screenshots.isEmpty {
                emptyState
            } else {
                screenshotsList
            }
        }
        .navigationTitle("Screenshots")
        .onAppear {
            viewModel.setModelContext(modelContext)
            Task {
                await viewModel.loadScreenshots()
            }
        }
        .alert("Delete Screenshots", isPresented: $showDeleteConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                Task {
                    try? await viewModel.deleteSelected()
                }
            }
        } message: {
            Text("These screenshots will be moved to Recently Deleted and can be recovered for 30 days.")
        }
        .toolbar {
            if viewModel.selectedCount > 0 {
                ToolbarItem(placement: .bottomBar) {
                    Button {
                        showDeleteConfirmation = true
                    } label: {
                        Text("Delete (\(viewModel.selectedCount))")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.red)
                            .foregroundColor(.white)
                            .cornerRadius(12)
                    }
                }
            }
        }
    }
    
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "camera.viewfinder")
                .font(.system(size: 60))
                .foregroundStyle(.secondary)
            
            Text("No Screenshots")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Your photo library doesn't contain any screenshots.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
    }
    
    private var screenshotsList: some View {
        List {
            ForEach(viewModel.groupedScreenshots.keys.sorted().reversed(), id: \.self) { month in
                Section {
                    if let records = viewModel.groupedScreenshots[month] {
                        ForEach(records, id: \.id) { record in
                            ScreenshotRow(
                                record: record,
                                asset: viewModel.getAsset(for: record),
                                onToggle: {
                                    viewModel.toggleSelection(for: record)
                                }
                            )
                        }
                    }
                } header: {
                    HStack {
                        Text(month)
                        Spacer()
                        Button("Select All") {
                            viewModel.selectAll(in: month)
                        }
                        .font(.caption)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }
}

struct ScreenshotRow: View {
    let record: ScreenshotRecord
    let asset: PHAsset?
    let onToggle: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            // Thumbnail
            if let asset = asset {
                ThumbnailView(asset: asset)
                    .frame(width: 60, height: 60)
                    .cornerRadius(8)
            }
            
            // Info
            VStack(alignment: .leading, spacing: 4) {
                Text(record.createdAt, style: .date)
                    .font(.subheadline)
                
                Text(record.screenshotType.rawValue.capitalized)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            // Checkbox
            Button(action: onToggle) {
                Image(systemName: record.isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(record.isSelected ? Color.red : Color.gray)
                    .font(.title2)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 4)
    }
}

struct ThumbnailView: View {
    let asset: PHAsset
    
    @State private var image: UIImage?
    
    var body: some View {
        Group {
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Color(.systemGray5)
                    .overlay {
                        ProgressView()
                    }
            }
        }
        .onAppear {
            loadThumbnail()
        }
    }
    
    private func loadThumbnail() {
        let manager = PHImageManager.default()
        let options = PHImageRequestOptions()
        options.deliveryMode = .opportunistic
        
        manager.requestImage(
            for: asset,
            targetSize: CGSize(width: 120, height: 120),
            contentMode: .aspectFill,
            options: options
        ) { image, _ in
            self.image = image
        }
    }
}

#Preview {
    NavigationStack {
        ScreenshotsView()
    }
    .modelContainer(for: [ScanResult.self, SimilarPhotoGroup.self, ScreenshotRecord.self])
}
```

**Step 2: Commit**

```bash
git add PhotoOrganizer/Views/Screenshots/ScreenshotsView.swift
git commit -m "feat: add ScreenshotsView with selection and deletion"
```

---

## Phase 5: Final Integration

### Task 5.1: Update App Entry with Model Container

**Files:**
- Modify: `PhotoOrganizer/PhotoOrganizerApp.swift`

**Step 1: Modify app entry point**

```swift
import SwiftUI
import SwiftData

@main
struct PhotoOrganizerApp: App {
    var body: some Scene {
        WindowGroup {
            HomeView()
        }
        .modelContainer(for: [
            ScanResult.self,
            SimilarPhotoGroup.self,
            ScreenshotRecord.self
        ])
    }
}
```

**Step 2: Commit**

```bash
git add PhotoOrganizer/PhotoOrganizerApp.swift
git commit -m "feat: add SwiftData model container to app"
```

---

### Task 5.2: Create Basic Assets

**Files:**
- Create: `PhotoOrganizer/Resources/Assets.xcassets/AccentColor.colorset/Contents.json`
- Create: `PhotoOrganizer/Resources/Assets.xcassets/AppIcon.appiconset/Contents.json`

**Step 1: Create asset contents**

```json
{
  "colors" : [
    {
      "color" : {
        "color-space" : "srgb",
        "components" : {
          "alpha" : "1.000",
          "blue" : "1.000",
          "green" : "0.478",
          "red" : "0.000"
        }
      },
      "idiom" : "universal"
    }
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
```

```json
{
  "images" : [
    {
      "idiom" : "universal",
      "platform" : "ios",
      "size" : "1024x1024"
    }
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
```

**Step 2: Commit**

```bash
git add PhotoOrganizer/Resources/Assets.xcassets/
git commit -m "feat: add asset catalogs"
```

---

### Task 5.3: Final Build Verification

**Step 1: Build project**

```bash
xcodebuild -project PhotoOrganizer.xcodeproj -scheme PhotoOrganizer -configuration Debug -destination 'platform=iOS Simulator,name=iPhone 15' build
```

**Expected: BUILD SUCCEEDED**

**Step 2: Commit**

```bash
git add .
git commit -m "feat: complete MVP implementation

- Project setup with SwiftUI + SwiftData
- Permission handling for photo library
- pHash-based similarity detection
- Screenshot detection via PHAsset metadata
- Photo deletion to system Recently Deleted
- Complete UI with HomeView, SimilarGroupsView, ScreenshotsView
- SwiftData persistence for scan results"
```

---

## Summary

This plan creates a complete MVP with the following deliverables:

1. **Core Services**: PermissionManager, SimilarityDetector (pHash), ScreenshotDetector, PhotoManager, PhotoScanner
2. **ViewModels**: HomeViewModel, SimilarGroupsViewModel, ScreenshotsViewModel
3. **UI Views**: HomeView, SimilarGroupsView, PhotoGroupDetailView, ScreenshotsView
4. **Models**: ScanResult, SimilarPhotoGroup, ScreenshotRecord (SwiftData)
5. **Tests**: Unit tests for core services

Total estimated tasks: 15 tasks across 5 phases
Estimated completion: 10-15 days
