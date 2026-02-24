import SwiftUI
import SwiftData
import Photos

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
