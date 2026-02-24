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
