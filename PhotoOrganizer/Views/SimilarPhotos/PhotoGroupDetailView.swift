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
