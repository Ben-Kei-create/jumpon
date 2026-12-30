import Foundation

/// The bundled bands use inclusive whole-metre ranges.
public struct CommentBand: Codable, Hashable {
    public let band: String
    public let min: Double
    public let max: Double
    public let lines: [String]

    public init(band: String, min: Double, max: Double, lines: [String]) {
        self.band = band
        self.min = min
        self.max = max
        self.lines = lines
    }

    var isValid: Bool {
        min.isFinite && max.isFinite && min >= 0 && max >= min &&
        !band.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !lines.isEmpty
    }

    func contains(height: Double) -> Bool {
        guard isValid, height.isFinite, height >= 0 else { return false }
        let metres = height.rounded(.down)
        return metres >= min && metres <= max
    }

    public func randomLine() -> String {
        lines.randomElement() ?? "記録されました。"
    }
}

/// Game-flavour comments are separate from factual educational information.
struct HeightCommentDatabase {
    static let shared = HeightCommentDatabase(
        bands: StageDataLoader.loadStagesData(from: "Stages")?.resultLines ?? []
    )

    private let bands: [CommentBand]

    init(bands: [CommentBand]) {
        self.bands = bands.filter(\.isValid).sorted { $0.min < $1.min }
    }

    func matchingBand(for height: Double) -> CommentBand? {
        bands.first { $0.contains(height: height) }
    }

    func getComment(for height: Double) -> (label: String, comment: String) {
        if let band = matchingBand(for: height) {
            return (band.band, band.randomLine())
        }
        return ("プレイ記録", "今回の記録を確認しましょう。")
    }
}
