import Foundation

// ==========================================
// 高精度高度帯マッピングシステム
// ==========================================

/// 高度帯の定義
public struct CommentBand: Codable, Hashable {
    public let band: String // Corresponds to label in Stages.json
    public let min: Double
    public let max: Double
    public let lines: [String]
    
    // Internal properties for faster lookup, not part of JSON decoding
    let minLog: Double
    let maxLog: Double
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        band = try container.decode(String.self, forKey: .band)
        min = try container.decode(Double.self, forKey: .min)
        max = try container.decode(Double.self, forKey: .max)
        lines = try container.decode([String].self, forKey: .lines)
        
        self.minLog = min > 0 ? log10(min) : -Double.infinity
        self.maxLog = max.isFinite ? log10(max) : Double.infinity
    }
    
    public init(band: String, min: Double, max: Double, lines: [String]) {
        self.band = band
        self.min = min
        self.max = max
        self.lines = lines
        
        self.minLog = min > 0 ? log10(min) : -Double.infinity
        self.maxLog = max.isFinite ? log10(max) : Double.infinity
    }
    
    func containsLog(_ logAltitude: Double) -> Bool {
        return logAltitude >= minLog && logAltitude < maxLog
    }
    
    public func randomLine() -> String {
        lines.randomElement() ?? "記録された。"
    }
}

/// 高度に応じたシュールなコメントを提供
struct HeightCommentDatabase {
    static let shared = HeightCommentDatabase()
    
    private let bands: [CommentBand]
    
    private init() {
        // Load bands from Stages.json
        guard let url = Bundle.main.url(forResource: "Stages", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let stagesData = try? JSONDecoder().decode(StagesData.self, from: data) else {
            print("Failed to load Stages.json")
            self.bands = []
            return
        }
        self.bands = stagesData.resultLines
    }
    
    func getComment(for height: Double) -> (label: String, comment: String) {
        guard height > 0 else {
            // Default to first band if height is 0 or negative
            if let firstBand = bands.first {
                return (firstBand.band, firstBand.randomLine())
            } else {
                return ("Unknown", "Failed to load comment bands.")
            }
        }
        
        let logHeight = log10(height)
        
        // Binary search
        var left = 0
        var right = bands.count - 1
        
        while left <= right {
            let mid = left + (right - left) / 2
            let band = bands[mid]
            
            if band.containsLog(logHeight) {
                return (band.band, band.randomLine())
            } else if logHeight < band.minLog {
                right = mid - 1
            } else {
                left = mid + 1
            }
        }
        
        // Fallback if no band is found (should not happen with comprehensive bands)
        // Find the closest band if the height is outside the defined ranges
        if let firstBand = bands.first, height < firstBand.min {
            return (firstBand.band, firstBand.randomLine())
        } else if let lastBand = bands.last, height > lastBand.max {
            return (lastBand.band, lastBand.randomLine())
        }
        
        return ("Unknown", "No suitable comment band found.")
    }
}
