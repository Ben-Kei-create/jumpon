import Foundation
import SwiftUI
import Combine

/// ストリーク（連続日数）管理システム
@MainActor
class StreakManager: ObservableObject {
    @Published var count: Int = 0
    @Published var lastPlayDate: Date?
    @Published var hasStreakFreeze: Bool = true
    
    private let userDefaults = UserDefaults.standard
    private let streakKey = "streak_count"
    private let lastPlayKey = "last_play_date"
    private let freezeKey = "has_freeze"
    
    init() {
        loadStreak()
    }
    
    private let freezeWeekKey = "streak_freeze_week"
    private var freezeWeek: Date?

    private var progress: StreakProgress {
        StreakProgress(count: count, lastPlay: lastPlayDate,
                       freezeAvailable: hasStreakFreeze, freezeWeek: freezeWeek)
    }

    var displayedCount: Int { progress.displayedCount(on: Date(), calendar: .current) }

    func recordPlay(on date: Date = Date()) {
        var state = progress
        state.record(on: date, calendar: .current)
        count = state.count
        lastPlayDate = state.lastPlay
        hasStreakFreeze = state.freezeAvailable
        freezeWeek = state.freezeWeek
        userDefaults.set(count, forKey: streakKey)
        userDefaults.set(lastPlayDate, forKey: lastPlayKey)
        userDefaults.set(hasStreakFreeze, forKey: freezeKey)
        userDefaults.set(freezeWeek, forKey: freezeWeekKey)
    }

    private func loadStreak() {
        count = max(0, userDefaults.integer(forKey: streakKey))
        lastPlayDate = userDefaults.object(forKey: lastPlayKey) as? Date
        hasStreakFreeze = lastPlayDate == nil || userDefaults.bool(forKey: freezeKey)
        freezeWeek = userDefaults.object(forKey: freezeWeekKey) as? Date
    }

    // MARK: - Visual Effects
    
    /// ストリークに基づく温度（ケルビン）
    var temperature: Double {
        300.0 + Double(displayedCount) * 10.0  // 基準300K + 10K/日
    }
    
    /// 温度に基づく発光色
    var glowColor: Color {
        switch temperature {
        case ..<1000:
            return .red.opacity(0.3)  // 赤外線（見えない）
        case 1000..<3000:
            return .red               // 赤熱
        case 3000..<5000:
            return .orange            // 橙熱
        case 5000..<7000:
            return .yellow            // 黄色（太陽表面温度）
        case 7000..<10000:
            return .white             // 白熱
        default:
            return .blue              // 青白（高温星）
        }
    }
    
    /// オーラの強度
    var auraIntensity: Double {
        min(1.0, Double(displayedCount) / 100.0)
    }
    
    /// 人間が読みやすい温度表示
    var temperatureString: String {
        String(format: "%.0f K", temperature)
    }
}
