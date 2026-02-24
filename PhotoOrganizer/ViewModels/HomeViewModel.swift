import Foundation
import SwiftUI
import SwiftData

@MainActor
class HomeViewModel: ObservableObject {
    
    @Published var permissionStatus: PhotoPermissionStatus = .notDetermined
    @Published var lastScanResult: ScanResult?
    @Published var threshold: Double = 0.5
    @Published var isScanning = false
    @Published var scanProgress: ScanProgress?
    @Published var showPermissionDenied = false
    @Published var error: Error?
    
    private let permissionManager = PermissionManager()
    private let scanner = PhotoScanner()
    private var modelContext: ModelContext?
    
    var hasPermission: Bool {
        permissionStatus == .authorized || permissionStatus == .limited
    }
    
    func setModelContext(_ context: ModelContext) {
        self.modelContext = context
    }
    
    func checkPermission() async {
        permissionStatus = await permissionManager.checkPermissionStatus()
        
        if permissionStatus == .notDetermined {
            permissionStatus = await permissionManager.requestPermission()
        }
        
        showPermissionDenied = permissionStatus == .denied || permissionStatus == .restricted
    }
    
    func requestPermission() async {
        permissionStatus = await permissionManager.requestPermission()
        showPermissionDenied = permissionStatus == .denied || permissionStatus == .restricted
    }
    
    func startScan() async {
        guard hasPermission else {
            await checkPermission()
            return
        }
        
        isScanning = true
        
        // Set up progress callback
        scanner.onProgress = { [weak self] current, total in
            Task { @MainActor in
                self?.scanProgress = ScanProgress(current: current, total: total, phase: .fetching)
            }
        }
        
        do {
            let result = try await scanner.scan(
                isIncremental: lastScanResult != nil,
                threshold: threshold
            )
            
            lastScanResult = result
            
            // Save to SwiftData
            if let context = modelContext {
                context.insert(result)
                try context.save()
            }
            
            isScanning = false
        } catch {
            self.error = error
            isScanning = false
        }
    }
    
    func cancelScan() {
        scanner.cancel()
        isScanning = false
    }
    
    // MARK: - Computed Properties
    
    var thresholdLabel: String {
        if threshold < 0.3 { return "Loose" }
        if threshold < 0.7 { return "Medium" }
        return "Strict"
    }
    
    var lastScanDateText: String? {
        guard let date = lastScanResult?.scanDate else { return nil }
        
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return "Last scan: \(formatter.localizedString(for: date, relativeTo: Date()))"
    }
}
