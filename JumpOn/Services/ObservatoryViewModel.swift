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
    
    /// ランドマーク発見チェック（±5%の範囲）
    func checkDiscovery(currentAltitude: Double) -> Landmark? {
        for landmark in allLandmarks {
            let tolerance = landmark.altitude * 0.05  // ±5%の範囲
            
            if abs(currentAltitude - landmark.altitude) <= tolerance {
                if observatory.discover(landmark.id) {
                    // 新発見！
                    saveObservatory()
                    return landmark
                }
            }
        }
        return nil
    }
    
    /// 指定されたランドマークが発見済みか
    func isDiscovered(_ landmarkId: String) -> Bool {
        observatory.discoveredLandmarks.contains(landmarkId)
    }
    
    /// 図鑑完成度
    var completionRate: Double {
        observatory.completionRate(totalLandmarks: allLandmarks.count)
    }
    
    /// 完成度のパーセンテージ表示
    var completionPercentage: String {
        String(format: "%.0f%%", completionRate * 100)
    }
    
    /// 発見済みランドマーク数
    var discoveredCount: Int {
        observatory.discoveredLandmarks.count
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
