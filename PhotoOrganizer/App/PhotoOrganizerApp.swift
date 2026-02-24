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
