import SwiftUI
import SwiftData

struct HomeView: View {
    @StateObject private var viewModel = HomeViewModel()
    @Environment(\.modelContext) private var modelContext
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                // Header
                VStack(spacing: 8) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 60))
                        .foregroundStyle(.blue)
                    
                    Text("Photo Organizer")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                }
                .padding(.top, 40)
                
                // Scan Button
                if viewModel.isScanning {
                    scanningView
                } else {
                    scanButton
                }
                
                // Stats
                if let result = viewModel.lastScanResult {
                    statsView(result: result)
                }
                
                // Threshold Slider
                thresholdSlider
                
                Spacer()
                
                // Navigation Links
                navigationLinks
            }
            .padding()
            .onAppear {
                viewModel.setModelContext(modelContext)
                Task {
                    await viewModel.checkPermission()
                }
            }
            .alert("Permission Required", isPresented: $viewModel.showPermissionDenied) {
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("Please allow photo library access in Settings to use this app.")
            }
        }
    }
    
    // MARK: - Subviews
    
    private var scanButton: some View {
        Button {
            Task {
                await viewModel.startScan()
            }
        } label: {
            Label("Start Scan", systemImage: "magnifyingglass")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
                .background(viewModel.hasPermission ? Color.blue : Color.gray)
                .foregroundColor(.white)
                .cornerRadius(12)
        }
        .disabled(!viewModel.hasPermission)
    }
    
    private var scanningView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.5)
            
            if let progress = viewModel.scanProgress {
                Text(progress.phase.rawValue)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                
                ProgressView(value: Double(progress.current), total: Double(progress.total))
                    .padding(.horizontal)
            }
            
            Button("Cancel") {
                viewModel.cancelScan()
            }
            .foregroundStyle(.red)
        }
        .padding()
    }
    
    private func statsView(result: ScanResult) -> some View {
        VStack(spacing: 12) {
            HStack {
                StatCard(
                    title: "Similar Groups",
                    value: "\(result.similarGroupCount)",
                    icon: "photo.stack",
                    color: .orange
                )
                
                StatCard(
                    title: "Screenshots",
                    value: "\(result.totalScreenshots)",
                    icon: "camera.viewfinder",
                    color: .purple
                )
            }
            
            if let dateText = viewModel.lastScanDateText {
                Text(dateText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
    
    private var thresholdSlider: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Similarity")
                    .font(.subheadline)
                Spacer()
                Text(viewModel.thresholdLabel)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            
            Slider(value: $viewModel.threshold, in: 0...1, step: 0.1)
                .tint(.blue)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private var navigationLinks: some View {
        HStack(spacing: 16) {
            NavigationLink {
                SimilarGroupsView()
            } label: {
                FeatureCard(
                    title: "Similar Photos",
                    icon: "photo.stack",
                    color: .orange
                )
            }
            
            NavigationLink {
                ScreenshotsView()
            } label: {
                FeatureCard(
                    title: "Screenshots",
                    icon: "camera.viewfinder",
                    color: .purple
                )
            }
        }
    }
}

// MARK: - Supporting Views

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
            
            Text(value)
                .font(.title)
                .fontWeight(.bold)
            
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct FeatureCard: View {
    let title: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title)
                .foregroundStyle(color)
            
            Text(title)
                .font(.headline)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

#Preview {
    HomeView()
        .modelContainer(for: [ScanResult.self, SimilarPhotoGroup.self, ScreenshotRecord.self])
}
