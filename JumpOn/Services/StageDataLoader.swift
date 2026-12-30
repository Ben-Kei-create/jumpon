import Foundation

class StageDataLoader {
    static func loadStagesData(from fileName: String) -> StagesData? {
        guard let url = Bundle.main.url(forResource: fileName, withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return decode(data)
    }

    static func decode(_ data: Data) -> StagesData? {
        guard let value = try? JSONDecoder().decode(StagesData.self, from: data),
              !value.stages.isEmpty, !value.resultLines.isEmpty,
              Set(value.stages.map(\.id)).count == value.stages.count,
              Set(value.resultLines.map(\.band)).count == value.resultLines.count,
              value.resultLines.allSatisfy(\.isValid) else { return nil }
        let bandIDs = Set(value.resultLines.map(\.band))
        guard value.stages.allSatisfy({ stage in
            stage.id > 0 && stage.heightMeters.isFinite && stage.heightMeters >= 0 &&
            !stage.label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            bandIDs.contains(stage.resultBand)
        }) else { return nil }
        return value
    }
}
