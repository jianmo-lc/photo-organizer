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
