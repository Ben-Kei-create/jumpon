import Foundation

/// ランドマーク（到達地点）の定義
struct Landmark: Identifiable, Codable {
    let id: String
    let name: String
    let altitude: Double
    let description: String
    let icon: String
    let category: Category
    
    var quantityLabel: String {
        switch category {
        case .earth: return "標高"
        case .atmosphere: return "代表高度"
        case .space: return id == "moon" ? "平均距離" : "代表軌道高度"
        case .stellar, .galactic: return "参考距離"
        }
    }

    /// Keep mountain elevations in metres, rather than rounding 3,776 m to 4 km.
    var displayQuantity: String {
        if category == .earth {
            return String(format: "%.0f m", altitude)
        } else if altitude >= 9.461e15 {
            return String(format: "%.1f 光年", altitude / 9.461e15)
        } else if altitude >= 1.496e11 {
            return String(format: "%.1f AU", altitude / 1.496e11)
        } else if altitude >= 1_000 {
            return String(format: "%.0f km", altitude / 1_000)
        }
        return String(format: "%.0f m", altitude)
    }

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
    
    enum CollectionFilter: String, CaseIterable {
        case all = "すべて"
        case discovered = "発見済み"
        case remaining = "未発見"
        case reference = "参考地点"
    }

    enum CollectionOrder: String, CaseIterable {
        case altitude = "高度・距離順"
        case discovery = "発見日順"
    }

    func visibleLandmarks(filter: CollectionFilter, order: CollectionOrder) -> [Landmark] {
        let filtered = Landmark.allLandmarks.filter { landmark in
            let playable = landmark.altitude <= JumpProgress.stageGoal
            let discovered = discoveredLandmarks.contains(landmark.id)
            switch filter {
            case .all: return true
            case .discovered: return playable && discovered
            case .remaining: return playable && !discovered
            case .reference: return !playable
            }
        }
        return filtered.sorted { lhs, rhs in
            if order == .discovery {
                // Reference points and undiscovered landmarks have no current-stage discovery date.
                let left = lhs.altitude <= JumpProgress.stageGoal && discoveredLandmarks.contains(lhs.id)
                    ? firstReachDates[lhs.id] ?? .distantFuture : .distantFuture
                let right = rhs.altitude <= JumpProgress.stageGoal && discoveredLandmarks.contains(rhs.id)
                    ? firstReachDates[rhs.id] ?? .distantFuture : .distantFuture
                if left != right { return left < right }
            }
            if lhs.altitude != rhs.altitude { return lhs.altitude < rhs.altitude }
            return lhs.id < rhs.id
        }
    }

    /// 図鑑の完成度
    func completionRate(eligibleLandmarks: [Landmark]) -> Double {
        guard !eligibleLandmarks.isEmpty else { return 0 }
        return Double(discoveredCount(in: eligibleLandmarks)) / Double(eligibleLandmarks.count)
    }

    func discoveredCount(in landmarks: [Landmark]) -> Int {
        discoveredLandmarks.intersection(Set(landmarks.map(\.id))).count
    }

    /// A completed run counts once for every reachable milestone it passed.
    /// Preserve previously discovered IDs even when the current stage is shorter.
    mutating func recordRun(maxHeight: Double) -> [Landmark] {
        guard maxHeight.isFinite, maxHeight > 0 else { return [] }
        return Landmark.playableLandmarks.filter { landmark in
            guard maxHeight >= landmark.altitude else { return false }
            return discover(landmark.id)
        }
    }
}

/// 全ランドマークデータ
extension Landmark {
    static var playableLandmarks: [Landmark] {
        allLandmarks.filter { $0.altitude <= JumpProgress.stageGoal }.sorted { $0.altitude < $1.altitude }
    }

    static let allLandmarks: [Landmark] = [
        // 地球
        Landmark(id: "fujisan", name: "富士山", altitude: 3776, description: "海面を基準とした日本最高峰の標高。ゲーム内のジャンプ高度とは異なる。", icon: "mountain.2.fill", category: .earth),
        Landmark(id: "everest", name: "エベレスト", altitude: 8848, description: "海面から測った世界最高峰の標高（概数）。", icon: "mountain.2.fill", category: .earth),
        
        // 大気圏
        Landmark(id: "cruising", name: "旅客機巡航高度", altitude: 12000, description: "巡航高度は機種や運航条件により異なる", icon: "airplane", category: .atmosphere),
        Landmark(id: "ozone", name: "オゾン層", altitude: 25000, description: "紫外線を吸収", icon: "shield.fill", category: .atmosphere),
        Landmark(id: "aurora", name: "オーロラ帯", altitude: 100000, description: "熱圏", icon: "sparkles", category: .atmosphere),
        
        // 宇宙
        Landmark(id: "iss", name: "国際宇宙ステーション", altitude: 408000, description: "有人施設", icon: "building.2.fill", category: .space),
        Landmark(id: "moon", name: "月", altitude: 384400000, description: "地球から月までの平均距離。実際の距離は変化する。", icon: "moon.fill", category: .space),
        
        // 恒星系
        Landmark(id: "mars", name: "火星最接近", altitude: 5.5e10, description: "赤い惑星", icon: "circle.fill", category: .stellar),
        Landmark(id: "jupiter", name: "木星", altitude: 5.9e11, description: "巨大ガス惑星", icon: "circle.fill", category: .stellar),
        Landmark(id: "neptune", name: "海王星", altitude: 4.5e12, description: "太陽系最遠", icon: "circle.fill", category: .stellar),
        Landmark(id: "1ly", name: "1光年地点", altitude: 9.461e15, description: "光が1年で進む距離", icon: "light.max", category: .stellar),
        Landmark(id: "proxima", name: "プロキシマ・ケンタウリ", altitude: 4e16, description: "最も近い恒星", icon: "star.fill", category: .stellar),
        
        // 銀河系
        Landmark(id: "milkyway_center", name: "天の川銀河中心", altitude: 2.5e20, description: "超巨大ブラックホール", icon: "sparkle", category: .galactic),
        Landmark(id: "andromeda", name: "アンドロメダ銀河", altitude: 2.4e22, description: "最も近い大銀河", icon: "star.circle.fill", category: .galactic),
        Landmark(id: "cosmic_horizon", name: "宇宙の地平線", altitude: 4.35e26, description: "観測可能な宇宙の半径は概算約460億光年。宇宙全体の端を意味しない。", icon: "infinity", category: .galactic)
    ]
}

/// Optional learning check; never modifies game progress or history.
struct ScienceQuestion: Identifiable {
    let id: String
    let prompt: String
    let choices: [String]
    let correctIndex: Int
    let explanation: String

    static let questions: [ScienceQuestion] = [
        .init(id: "units", prompt: "10 kmは何m？",
              choices: ["100 m", "1,000 m", "10,000 m"], correctIndex: 2,
              explanation: "1 km = 1,000 mなので、10 kmは10,000 mです。このゲームの目標の単位を比べてみましょう。"),
        .init(id: "lightyear", prompt: "光年は何を表す単位？",
              choices: ["距離", "時間", "速さ"], correctIndex: 0,
              explanation: "光が真空中を1年間に進む距離です。名前に「年」が入っていますが、時間ではありません。"),
        .init(id: "moon", prompt: "地球から月までの距離はいつも同じ？",
              choices: ["いつも同じ", "変化する"], correctIndex: 1,
              explanation: "月は地球の周りを公転しており、距離は変化します。図鑑の約384,400 kmは平均距離です。"),
        .init(id: "comparison", prompt: "ゲームで富士山の標高に相当する高度を記録したら、実際に山に登ったことになる？",
              choices: ["なる", "ならない"], correctIndex: 1,
              explanation: "数値を比較するためのゲーム内高度です。実際の標高や移動とは異なります。")
    ]
}

struct ScienceReview {
    private(set) var answers: [String: Int] = [:]
    var score: Int {
        ScienceQuestion.questions.filter { answers[$0.id] == $0.correctIndex }.count
    }
    var answeredCount: Int { answers.count }
    var progress: Double { Double(answeredCount) / Double(ScienceQuestion.questions.count) }
    var complete: Bool { answeredCount == ScienceQuestion.questions.count }

    enum ChoiceState: Equatable {
        case available, correct, selectedIncorrect, other
    }

    func choiceState(question: ScienceQuestion, choice: Int) -> ChoiceState {
        guard let selected = answers[question.id] else { return .available }
        if choice == question.correctIndex { return .correct }
        return choice == selected ? .selectedIncorrect : .other
    }

    @discardableResult
    mutating func answer(questionID: String, choice: Int) -> Bool {
        guard let question = ScienceQuestion.questions.first(where: { $0.id == questionID }),
              answers[questionID] == nil, question.choices.indices.contains(choice) else { return false }
        answers[questionID] = choice
        return true
    }
}
