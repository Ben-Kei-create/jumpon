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
        if maxHeight >= 10_000 { return .targetReached }
        return isGrounded ? .landed : nil
    }

    mutating func finish(_ outcome: Outcome) -> Result? {
        guard isActive else { return nil }
        phase = .ended
        return Result(maxHeight: maxHeight, reachedEscapeSpeed: reachedEscapeSpeed, outcome: outcome)
    }

    mutating func cancel() { phase = .ended }
}
