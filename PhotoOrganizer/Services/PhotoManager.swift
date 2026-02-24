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
