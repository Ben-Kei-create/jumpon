import Foundation

/// A single game session. Termination and result delivery are one-shot.
struct JumpRun {
    enum Outcome: Equatable {
        case targetReached, landed, missedTap, endedByPlayer

        var label: String {
            switch self {
            case .targetReached: return "目標達成！"
            case .landed: return "着地"
            case .missedTap: return "タイミングミス"
            case .endedByPlayer: return "プレイ終了"
            }
        }
    }

    struct Result: Equatable {
        let maxHeight: Double
        let reachedEscapeSpeed: Bool
        let outcome: Outcome
    }

    private enum Phase { case idle, ready, jumping, ended }
    private var phase = Phase.idle
    private(set) var maxHeight: Double = 0
    private var reachedEscapeSpeed = false
    var isActive: Bool { phase == .ready || phase == .jumping }
    var canJump: Bool { phase == .ready }

    mutating func start() -> Bool {
        guard phase == .idle else { return false }
        phase = .ready
        return true
    }

    mutating func registerJump() -> Bool {
        guard phase == .ready else { return false }
        phase = .jumping
        return true
    }

    mutating func observe(height: Double, reachedEscapeSpeed: Bool) {
        guard phase == .jumping else { return }
        if height.isFinite { maxHeight = max(maxHeight, height) }
        self.reachedEscapeSpeed = self.reachedEscapeSpeed || reachedEscapeSpeed
    }

    func automaticOutcome(isGrounded: Bool) -> Outcome? {
        guard phase == .jumping else { return nil }
        if maxHeight >= JumpProgress.stageGoal { return .targetReached }
        return isGrounded ? .landed : nil
    }

    mutating func finish(_ outcome: Outcome) -> Result? {
        guard isActive else { return nil }
        phase = .ended
        return Result(maxHeight: maxHeight, reachedEscapeSpeed: reachedEscapeSpeed, outcome: outcome)
    }

    mutating func cancel() { phase = .ended }
}

/// Visual timing gauge: independent of the physics or simulation settings.
enum TapTiming: String, Equatable {
    case miss = "MISS", good = "GOOD", perfect = "PERFECT"

    static func grade(fill: Double) -> Self {
        guard fill.isFinite else { return .miss }
        if fill > 80 { return .perfect }
        if fill > 20 { return .good }
        return .miss
    }

    var hint: String {
        switch self {
        case .miss: return "タイミングを待とう"
        case .good: return "もう少しでパーフェクト"
        case .perfect: return "今！"
        }
    }
}

/// Keep the best actual result, rejecting invalid data and never lowering a record.
struct JumpProgress {
    static let stageGoal = 10_000.0
    private(set) var bestHeight: Double

    init(bestHeight: Double = 0) {
        self.bestHeight = bestHeight.isFinite ? max(0, bestHeight) : 0
    }

    @discardableResult
    mutating func record(height: Double) -> Bool {
        guard height.isFinite, height > bestHeight else { return false }
        bestHeight = height
        return true
    }

    var goalFraction: Double { min(bestHeight / Self.stageGoal, 1) }
}
