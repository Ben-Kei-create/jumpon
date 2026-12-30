import Foundation

/// A single game session. Termination and result delivery are one-shot.
struct JumpRun {
    enum Outcome: String, Codable, Equatable {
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

    struct Result: Codable, Equatable {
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

/// Local history, bounded to a small recent window. Old best-height data is independent.
struct JumpHistory: Codable {
    struct Entry: Codable, Identifiable {
        let id: UUID
        let date: Date
        let result: JumpRun.Result
    }

    private(set) var entries: [Entry] = []
    static let capacity = 50

    mutating func record(id: UUID, date: Date, result: JumpRun.Result) {
        guard result.maxHeight.isFinite, result.maxHeight >= 0,
              !entries.contains(where: { $0.id == id }) else { return }
        entries.insert(Entry(id: id, date: date, result: result), at: 0)
        if entries.count > Self.capacity { entries.removeLast(entries.count - Self.capacity) }
    }

    func count(on date: Date, calendar: Calendar = .current) -> Int {
        entries.filter { calendar.isDate($0.date, inSameDayAs: date) }.count
    }
}

/// Local calendar streak with a single missed-day grace per Sunday-based week.
struct StreakProgress {
    var count: Int
    var lastPlay: Date?
    var freezeAvailable: Bool
    var freezeWeek: Date?

    mutating func record(on date: Date, calendar: Calendar) {
        var calendar = calendar
        calendar.firstWeekday = 1
        if let lastPlay, date < lastPlay { return }
        let week = calendar.dateInterval(of: .weekOfYear, for: date)?.start
        if freezeWeek == nil {
            // Preserve the old saved availability on migration until the next week.
            freezeWeek = lastPlay.flatMap { calendar.dateInterval(of: .weekOfYear, for: $0)?.start }
        }
        if week != freezeWeek {
            freezeAvailable = true
            freezeWeek = week
        }

        if let lastPlay {
            let elapsed = calendar.dateComponents([.day], from: calendar.startOfDay(for: lastPlay), to: calendar.startOfDay(for: date)).day ?? 0
            if elapsed == 0 { return }
            if elapsed == 1 {
                count = min(max(count, 1), Int.max - 1) + 1
            } else if elapsed == 2 && freezeAvailable {
                freezeAvailable = false
                count = min(max(count, 1), Int.max - 1) + 1
            } else {
                count = 1
            }
        } else {
            count = 1
        }
        lastPlay = date
    }

    func displayedCount(on date: Date, calendar: Calendar) -> Int {
        guard let lastPlay, date >= lastPlay else { return 0 }
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: lastPlay), to: calendar.startOfDay(for: date)).day ?? 0
        var weekCalendar = calendar
        weekCalendar.firstWeekday = 1
        let thisWeek = weekCalendar.dateInterval(of: .weekOfYear, for: date)?.start
        let previousWeek = freezeWeek ?? weekCalendar.dateInterval(of: .weekOfYear, for: lastPlay)?.start
        let grace = freezeAvailable || thisWeek != previousWeek
        return days <= 1 || (days == 2 && grace) ? max(0, count) : 0
    }
}
