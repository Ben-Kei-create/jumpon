import Foundation

/// ランドマーク（到達地点）の定義
struct Landmark: Identifiable, Codable {
    let id: String
    let name: String
    let altitude: Double
    let description: String
    let icon: String
    let category: Category
    
    enum Category: String, Codable, CaseIterable {
        case earth = "地球"
        case atmosphere = "大気圏"
        case space = "宇宙"
        case stellar = "恒星系"
        case galactic = "銀河系"
    }
}

/// 観測所データ（発見状態の管理）
struct Observatory: Codable {
    var discoveredLandmarks: Set<String> = []
    var firstReachDates: [String: Date] = [:]
    var totalReaches: [String: Int] = [:]
    
    /// 新しいランドマークを発見
    mutating func discover(_ landmarkId: String) -> Bool {
        if discoveredLandmarks.contains(landmarkId) {
            totalReaches[landmarkId, default: 0] += 1
            return false  // 既知
        } else {
            discoveredLandmarks.insert(landmarkId)
            firstReachDates[landmarkId] = Date()
            totalReaches[landmarkId] = 1
            return true  // 新発見！
        }
    }
    
    /// 図鑑の完成度
    func completionRate(totalLandmarks: Int) -> Double {
        Double(discoveredLandmarks.count) / Double(totalLandmarks)
    }
}

/// 全ランドマークデータ
extension Landmark {
    static let allLandmarks: [Landmark] = [
        // 地球
        Landmark(id: "fujisan", name: "富士山", altitude: 3776, description: "日本最高峰", icon: "mountain.2.fill", category: .earth),
        Landmark(id: "everest", name: "エベレスト", altitude: 8848, description: "地球最高峰", icon: "mountain.2.fill", category: .earth),
        
        // 大気圏
        Landmark(id: "cruising", name: "旅客機巡航高度", altitude: 12000, description: "成層圏下部", icon: "airplane", category: .atmosphere),
        Landmark(id: "ozone", name: "オゾン層", altitude: 25000, description: "紫外線を吸収", icon: "shield.fill", category: .atmosphere),
        Landmark(id: "aurora", name: "オーロラ帯", altitude: 100000, description: "熱圏", icon: "sparkles", category: .atmosphere),
        
        // 宇宙
        Landmark(id: "iss", name: "国際宇宙ステーション", altitude: 408000, description: "有人施設", icon: "building.2.fill", category: .space),
        Landmark(id: "moon", name: "月", altitude: 384400000, description: "地球の衛星", icon: "moon.fill", category: .space),
        
        // 恒星系
        Landmark(id: "mars", name: "火星最接近", altitude: 5.5e10, description: "赤い惑星", icon: "circle.fill", category: .stellar),
        Landmark(id: "jupiter", name: "木星", altitude: 5.9e11, description: "巨大ガス惑星", icon: "circle.fill", category: .stellar),
        Landmark(id: "neptune", name: "海王星", altitude: 4.5e12, description: "太陽系最遠", icon: "circle.fill", category: .stellar),
        Landmark(id: "1ly", name: "1光年地点", altitude: 9.461e15, description: "光が1年で進む距離", icon: "light.max", category: .stellar),
        Landmark(id: "proxima", name: "プロキシマ・ケンタウリ", altitude: 4e16, description: "最も近い恒星", icon: "star.fill", category: .stellar),
        
        // 銀河系
        Landmark(id: "milkyway_center", name: "天の川銀河中心", altitude: 2.5e20, description: "超巨大ブラックホール", icon: "sparkle", category: .galactic),
        Landmark(id: "andromeda", name: "アンドロメダ銀河", altitude: 2.4e22, description: "最も近い大銀河", icon: "star.circle.fill", category: .galactic),
        Landmark(id: "cosmic_horizon", name: "宇宙の地平線", altitude: 1.3e26, description: "観測可能な宇宙の果て", icon: "infinity", category: .galactic)
    ]
}
