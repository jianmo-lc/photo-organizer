import Foundation
import SwiftData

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
