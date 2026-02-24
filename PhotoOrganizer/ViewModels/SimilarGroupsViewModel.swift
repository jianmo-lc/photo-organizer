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
    
    func getAsset(for identifier: String) -> PHAsset? {
        return photoManager.findAsset(byIdentifier: identifier)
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
