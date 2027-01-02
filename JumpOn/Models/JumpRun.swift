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
        let timing: TapTiming?

        /// Explicitly shared current game result only; no personal or historical data.
        var shareText: String {
            var lines = ["JumpOn", "ゲーム内最高高度：\(JumpProgress.heightLabel(maxHeight))",
                         "結果：\(outcome.label)"]
            if let timing { lines.append("判定：\(timing.rawValue)") }
            return lines.joined(separator: "\n")
        }

        init(maxHeight: Double, reachedEscapeSpeed: Bool, outcome: Outcome, timing: TapTiming? = nil) {
            self.maxHeight = maxHeight
            self.reachedEscapeSpeed = reachedEscapeSpeed
            self.outcome = outcome
            self.timing = timing
        }
    }

    private enum Phase { case idle, ready, jumping, ended }
    private var phase = Phase.idle
    private(set) var maxHeight: Double = 0
    private var reachedEscapeSpeed = false
    private var timing: TapTiming?
    var isActive: Bool { phase == .ready || phase == .jumping }
    var canJump: Bool { phase == .ready }

    mutating func start() -> Bool {
        guard phase == .idle else { return false }
        phase = .ready
        return true
    }

    /// Store the first accepted tap; a repeated tap cannot overwrite its feedback.
    mutating func recordTiming(_ grade: TapTiming) {
        guard canJump, timing == nil else { return }
        timing = grade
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
        return Result(maxHeight: maxHeight, reachedEscapeSpeed: reachedEscapeSpeed, outcome: outcome, timing: timing)
    }

    mutating func cancel() { phase = .ended }
}

/// Visual timing gauge: independent of the physics or simulation settings.
enum TapTiming: String, Codable, Equatable {
    case miss = "MISS", good = "GOOD", perfect = "PERFECT"

    /// The existing visual triangle gauge repeats once every two seconds.
    static func gaugeFill(phase: Double) -> Double {
        guard phase.isFinite, phase >= 0 else { return 0 }
        let cycle = phase.truncatingRemainder(dividingBy: 1)
        return 100 * (1 - abs(2 * cycle - 1))
    }

    static let goodThreshold = 20.0
    static let perfectThreshold = 80.0

    static func grade(fill: Double) -> Self {
        guard fill.isFinite else { return .miss }
        if fill > perfectThreshold { return .perfect }
        if fill > goodThreshold { return .good }
        return .miss
    }

    var resultHint: String {
        switch self {
        case .miss: return "ゲージが低い時のタップでした。遊び方で判定を練習できます。"
        case .good: return "タイミングが合いました。次はゲージの見本も試してみましょう。"
        case .perfect: return "パーフェクト判定です！"
        }
    }

    var hint: String {
        switch self {
        case .miss: return "タイミングを待とう"
        case .good: return "もう少しでパーフェクト"
        case .perfect: return "今！"
        }
    }
}

/// Session-only guide examples. No game or persistent record is touched.
struct TimingExampleProgress {
    static let sampleFills: [Double] = [10, 50, 90]
    private(set) var tried: [TapTiming] = []

    @discardableResult
    mutating func tryExample(fill: Double) -> TapTiming {
        let grade = TapTiming.grade(fill: fill)
        if !tried.contains(grade) { tried.append(grade) }
        return grade
    }

    var complete: Bool { tried.count == Self.sampleFills.count }
}

/// Slower non-scoring practice only; the normal game's gauge remains unchanged.
enum TimingPracticePace: String, CaseIterable {
    case normal = "通常（2秒）"
    case slow = "ゆっくり（4秒）"

    var period: Double { self == .normal ? 2 : 4 }

    func fill(elapsed: Double) -> Double {
        guard elapsed.isFinite, elapsed >= 0 else { return 0 }
        return TapTiming.gaugeFill(phase: elapsed / period)
    }
}

/// Keep the best actual result, rejecting invalid data and never lowering a record.
struct JumpProgress {
    static let stageGoal = 10_000.0

    /// Display whole metres without rounding an unreached threshold upward.
    static func heightLabel(_ height: Double) -> String {
        let valid = height.isFinite ? max(0, height) : 0
        return String(format: "%.0f m", valid.rounded(.down))
    }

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

    func improvement(for height: Double) -> Double? {
        guard bestHeight > 0, height.isFinite, height > bestHeight else { return nil }
        return height - bestHeight
    }

    var goalFraction: Double { min(bestHeight / Self.stageGoal, 1) }

    /// Keep a nearly reached goal from displaying as 100% prematurely.
    var goalPercentLabel: String {
        "\(Int((min(bestHeight, Self.stageGoal) / (Self.stageGoal / 100)).rounded(.down)))%"
    }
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

    enum Filter: String, CaseIterable {
        case all = "すべて"
        case target = "目標達成"
        case perfect = "PERFECT"
        case good = "GOOD"
        case miss = "MISS"
        case unrecorded = "判定情報なし"

        func matches(_ entry: Entry) -> Bool {
            switch self {
            case .all: return true
            case .target: return entry.result.outcome == .targetReached
            case .perfect: return entry.result.timing == .perfect
            case .good: return entry.result.timing == .good
            case .miss: return entry.result.timing == .miss
            case .unrecorded: return entry.result.timing == nil
            }
        }
    }

    func matching(_ filter: Filter) -> [Entry] { entries.filter(filter.matches) }

    var bestSavedHeight: Double? { entries.map(\.result.maxHeight).filter { $0.isFinite && $0 >= 0 }.max() }
    var targetCount: Int { matching(.target).count }
    var perfectCount: Int { matching(.perfect).count }
    var recordedTimingCount: Int { entries.filter { $0.result.timing != nil }.count }

    /// Counts saved entries, not individual taps or all-time totals.
    struct TimingBreakdown: Equatable {
        let perfect: Int
        let good: Int
        let miss: Int
        let unrecorded: Int
        var recorded: Int { perfect + good + miss }
        var total: Int { recorded + unrecorded }
    }

    var timingBreakdown: TimingBreakdown {
        .init(perfect: matching(.perfect).count, good: matching(.good).count,
              miss: matching(.miss).count, unrecorded: matching(.unrecorded).count)
    }

    mutating func record(id: UUID, date: Date, result: JumpRun.Result) {
        guard result.maxHeight.isFinite, result.maxHeight >= 0,
              !entries.contains(where: { $0.id == id }) else { return }
        entries.insert(Entry(id: id, date: date, result: result), at: 0)
        if entries.count > Self.capacity { entries.removeLast(entries.count - Self.capacity) }
    }

    /// Remove only the recent-play log, not the separately stored progress.
    mutating func clear() { entries.removeAll() }

    struct DaySummary: Identifiable {
        var id: Date { date }
        let date: Date
        let count: Int
        let targetCount: Int
        let bestHeight: Double?
    }

    /// The seven local calendar dates including today, limited to retained history.
    func recentDays(through date: Date, calendar: Calendar = .current) -> [DaySummary] {
        let today = calendar.startOfDay(for: date)
        return (0..<7).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let daily = entries.filter { calendar.isDate($0.date, inSameDayAs: day) }
            return DaySummary(date: day, count: daily.count,
                              targetCount: daily.filter { $0.result.outcome == .targetReached }.count,
                              bestHeight: daily.map(\.result.maxHeight).filter { $0.isFinite && $0 >= 0 }.max())
        }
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

/// Presentation-only dimensions. No simulation values are changed.
struct JumpPlayfieldLayout {
    static func panelHeight(availableHeight: Double) -> Double {
        guard availableHeight.isFinite else { return 150 }
        return min(320, max(150, availableHeight * 0.34))
    }

    static func groundY(panelHeight: Double) -> Double {
        max(85, panelHeight * 0.73)
    }

    static func displaySink(rawSink: Double, panelHeight: Double) -> Double {
        guard rawSink.isFinite, panelHeight.isFinite else { return 0 }
        return min(max(rawSink, 0), max(0, (panelHeight - groundY(panelHeight: panelHeight) - 4) * 2))
    }
}
