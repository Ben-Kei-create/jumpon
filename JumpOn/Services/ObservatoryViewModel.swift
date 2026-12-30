import Foundation
import SwiftUI
import Combine

/// 観測所ビジネスロジック
@MainActor
class ObservatoryViewModel: ObservableObject {
    @Published var observatory: Observatory = Observatory()
    
    private let userDefaults = UserDefaults.standard
    private let observatoryKey = "observatory_data"
    
    // 全ランドマークデータ
    let allLandmarks = Landmark.allLandmarks
    
    init() {
        loadObservatory()
    }
    
    // MARK: - Discovery Logic
    
    /// 最高高度を通過したすべての到達地点を一度のプレイとして記録。
    func recordRun(maxHeight: Double) -> [Landmark] {
        var updated = observatory
        let discoveries = updated.recordRun(maxHeight: maxHeight)
        observatory = updated
        saveObservatory()
        return discoveries
    }

    /// 指定されたランドマークが発見済みか
    func isDiscovered(_ landmarkId: String) -> Bool {
        observatory.discoveredLandmarks.contains(landmarkId)
    }
    
    /// 図鑑完成度
    var completionRate: Double {
        observatory.completionRate(eligibleLandmarks: Landmark.playableLandmarks)
    }
    
    /// 完成度のパーセンテージ表示
    var completionPercentage: String {
        String(format: "%.0f%%", completionRate * 100)
    }
    
    /// 発見済みランドマーク数
    var discoveredCount: Int {
        observatory.discoveredCount(in: Landmark.playableLandmarks)
    }
    
    // MARK: - Persistence
    
    private func saveObservatory() {
        if let encoded = try? JSONEncoder().encode(observatory) {
            userDefaults.set(encoded, forKey: observatoryKey)
        }
    }
    
    private func loadObservatory() {
        if let data = userDefaults.data(forKey: observatoryKey),
           let decoded = try? JSONDecoder().decode(Observatory.self, from: data) {
            observatory = decoded
        }
    }
    
    // MARK: - Debug
    
    #if DEBUG
    /// 全ランドマーク解放（デバッグ用）
    func unlockAll() {
        for landmark in allLandmarks {
            _ = observatory.discover(landmark.id)
        }
        saveObservatory()
    }
    #endif
}
