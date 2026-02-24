import Foundation
import SwiftUI
import Photos
import SwiftData

@MainActor
class ScreenshotsViewModel: ObservableObject {
    
    @Published var screenshots: [ScreenshotRecord] = []
    @Published var groupedScreenshots: [String: [ScreenshotRecord]] = [:]
    @Published var isLoading = false
    @Published var selectedCount = 0
    
    private var modelContext: ModelContext?
    private let photoManager = PhotoManager()
    
    func setModelContext(_ context: ModelContext) {
        self.modelContext = context
    }
    
    func loadScreenshots() async {
        guard let context = modelContext else { return }
        
        isLoading = true
        
        let descriptor = FetchDescriptor<ScreenshotRecord>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        
        do {
            screenshots = try context.fetch(descriptor)
            groupByMonth()
            updateSelectedCount()
        } catch {
            print("Failed to load screenshots: \(error)")
        }
        
        isLoading = false
    }
    
    func toggleSelection(for record: ScreenshotRecord) {
        record.isSelected.toggle()
        updateSelectedCount()
        
        try? modelContext?.save()
    }
    
    func selectAll(in month: String) {
        guard let records = groupedScreenshots[month] else { return }
        
        let allSelected = records.allSatisfy { $0.isSelected }
        
        for record in records {
            record.isSelected = !allSelected
        }
        
        updateSelectedCount()
        try? modelContext?.save()
    }
    
    func deleteSelected() async throws {
        let selectedIds = screenshots.filter { $0.isSelected }.map { $0.localIdentifier }
        let assets = photoManager.findAssets(byIdentifiers: selectedIds)
        
        try await photoManager.deleteAssets(assets)
        
        // Remove from local storage
        if let context = modelContext {
            for record in screenshots.filter({ $0.isSelected }) {
                context.delete(record)
            }
            try context.save()
        }
        
        // Reload
        await loadScreenshots()
    }
    
    func getAsset(for record: ScreenshotRecord) -> PHAsset? {
        return photoManager.findAsset(byIdentifier: record.localIdentifier)
    }
    
    // MARK: - Private
    
    private func groupByMonth() {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        
        groupedScreenshots = Dictionary(grouping: screenshots) { record in
            formatter.string(from: record.createdAt)
        }
    }
    
    private func updateSelectedCount() {
        selectedCount = screenshots.filter { $0.isSelected }.count
    }
}
