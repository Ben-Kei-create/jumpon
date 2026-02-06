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
    
    // MARK: - Core Functions
    
    /// 毎日のストリークチェック
    func checkDailyStreak() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        guard let lastPlay = lastPlayDate else {
            // 初回プレイ
            startStreak()
            return
        }
        
        let lastPlayDay = calendar.startOfDay(for: lastPlay)
        let daysSince = calendar.dateComponents([.day], from: lastPlayDay, to: today).day ?? 0
        
        switch daysSince {
        case 0:
            // 今日既にプレイ済み
            break
            
        case 1:
            // 連続記録継続
            count += 1
            lastPlayDate = Date()
            saveStreak()
            
        default:
            // 途切れた
            if hasStreakFreeze {
                // 救済措置を使用
                useStreakFreeze()
                count += 1
                lastPlayDate = Date()
                saveStreak()
            } else {
                // リセット
                resetStreak()
            }
        }
    }
    
    /// ストリーク開始
    private func startStreak() {
        count = 1
        lastPlayDate = Date()
        saveStreak()
    }
    
    /// ストリークリセット
    func resetStreak() {
        count = 0
        lastPlayDate = nil
        saveStreak()
    }
    
    /// 救済措置を使用
    private func useStreakFreeze() {
        hasStreakFreeze = false
        userDefaults.set(false, forKey: freezeKey)
    }
    
    /// 週次リセット（毎週日曜日）
    func checkWeeklyFreezeReset() {
        let calendar = Calendar.current
        if calendar.component(.weekday, from: Date()) == 1 {  // 日曜日
            hasStreakFreeze = true
            userDefaults.set(true, forKey: freezeKey)
        }
    }
    
    // MARK: - Persistence
    
    private func saveStreak() {
        userDefaults.set(count, forKey: streakKey)
        userDefaults.set(lastPlayDate, forKey: lastPlayKey)
    }
    
    private func loadStreak() {
        count = userDefaults.integer(forKey: streakKey)
        lastPlayDate = userDefaults.object(forKey: lastPlayKey) as? Date
        hasStreakFreeze = userDefaults.bool(forKey: freezeKey)
        
        // 初回起動時はフリーズを有効化
        if lastPlayDate == nil {
            hasStreakFreeze = true
            userDefaults.set(true, forKey: freezeKey)
        }
    }
    
    // MARK: - Visual Effects
    
    /// ストリークに基づく温度（ケルビン）
    var temperature: Double {
        300.0 + Double(count) * 10.0  // 基準300K + 10K/日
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
        min(1.0, Double(count) / 100.0)
    }
    
    /// 人間が読みやすい温度表示
    var temperatureString: String {
        String(format: "%.0f K", temperature)
    }
}
