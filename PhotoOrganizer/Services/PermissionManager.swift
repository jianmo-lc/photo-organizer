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
