import Foundation
import SwiftData

enum ScreenshotType: String, Codable {
    case fullscreen
    case cropped
    case screenshot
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
