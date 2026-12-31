import Foundation

/// アイコンの種別
enum IconType: String, CaseIterable {
    case ground     // 地面
    case tower      // 東京タワー
    case mountain   // 富士山
    case stratosphere // 成層圏
    case moon       // 月
}

/// マップ上の到達点を表すモデル
struct MapNode: Identifiable {
    let id: UUID
    let name: String       // 例: "東京タワー"
    let altitude: Int      // 高度 (m)
    let isReached: Bool    // 到達済みか
    let iconType: IconType // アイコン種別
    var isPlayable: Bool { Double(altitude) <= JumpProgress.stageGoal }

    func remainingMeters(after height: Double) -> Int? {
        guard isPlayable else { return nil }
        let best = JumpProgress(bestHeight: height).bestHeight
        return Int(max(0, Double(altitude) - best).rounded(.up))
    }
    
    init(id: UUID = UUID(), name: String, altitude: Int, isReached: Bool, iconType: IconType) {
        self.id = id
        self.name = name
        self.altitude = altitude
        self.isReached = isReached
        self.iconType = iconType
    }
}

// MARK: - サンプルデータ
extension MapNode {
    static let sampleNodes: [MapNode] = [
        MapNode(name: "地面", altitude: 0, isReached: true, iconType: .ground),
        MapNode(name: "東京タワー", altitude: 333, isReached: true, iconType: .tower),
        MapNode(name: "富士山頂", altitude: 3776, isReached: true, iconType: .mountain),
        MapNode(name: "エベレスト", altitude: 8848, isReached: false, iconType: .mountain),
        MapNode(name: "10 km・ステージ目標", altitude: 10000, isReached: false, iconType: .stratosphere),
        MapNode(name: "成層圏の上端付近", altitude: 50000, isReached: false, iconType: .stratosphere),
        MapNode(name: "月までの平均距離（参考）", altitude: 384400000, isReached: false, iconType: .moon),
    ]

    static func nextMilestone(after height: Double) -> MapNode? {
        nodes(bestHeight: height).first { $0.isPlayable && !$0.isReached }
    }

    static func nodes(bestHeight: Double) -> [MapNode] {
        let best = JumpProgress(bestHeight: bestHeight).bestHeight
        return sampleNodes.map { node in
            MapNode(id: node.id, name: node.name, altitude: node.altitude,
                    isReached: node.isPlayable && Double(node.altitude) <= best, iconType: node.iconType)
        }
    }
}
