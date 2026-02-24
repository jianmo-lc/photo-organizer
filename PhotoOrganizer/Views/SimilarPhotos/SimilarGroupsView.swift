import SwiftUI
import SwiftData

struct SimilarGroupsView: View {
    @StateObject private var viewModel = SimilarGroupsViewModel()
    @Environment(\.modelContext) private var modelContext
    
    private let columns = [
        GridItem(.adaptive(minimum: 100))
    ]
    
    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView("Loading...")
            } else if viewModel.groups.isEmpty {
                emptyState
            } else {
                groupsList
            }
        }
        .navigationTitle("Similar Photos")
        .onAppear {
            viewModel.setModelContext(modelContext)
            Task {
                await viewModel.loadGroups()
            }
        }
    }
    
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "photo.stack")
                .font(.system(size: 60))
                .foregroundStyle(.secondary)
            
            Text("No Similar Photos")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Great! Your photo library doesn't have any duplicate photos.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
    }
    
    private var groupsList: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(viewModel.groups, id: \.id) { group in
                    NavigationLink {
                        PhotoGroupDetailView(group: group, viewModel: viewModel)
                    } label: {
                        GroupThumbnailCard(
                            group: group,
                            thumbnail: viewModel.groupThumbnails[group.id.uuidString]
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding()
        }
    }
}

struct GroupThumbnailCard: View {
    let group: SimilarPhotoGroup
    let thumbnail: UIImage?
    
    var body: some View {
        VStack(spacing: 8) {
            if let thumbnail = thumbnail {
                Image(uiImage: thumbnail)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 100, height: 100)
                    .clipped()
                    .cornerRadius(8)
            } else {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(.systemGray5))
                    .frame(width: 100, height: 100)
                    .overlay {
                        ProgressView()
                    }
            }
            
            Text("\(group.photoIds.count) similar")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    NavigationStack {
        SimilarGroupsView()
    }
    .modelContainer(for: [ScanResult.self, SimilarPhotoGroup.self, ScreenshotRecord.self])
}
