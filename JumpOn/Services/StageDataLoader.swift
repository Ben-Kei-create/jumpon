//
//  StageDataLoader.swift
//  JumpOn
//
//  Created by fumiswt on 2024/02/06.
//

import Foundation

class StageDataLoader {
    static func loadStages(from fileName: String) -> [Stage] {
        guard let url = Bundle.main.url(forResource: fileName, withExtension: "json") else {
            fatalError("Failed to find \(fileName).json in bundle.")
        }

        guard let data = try? Data(contentsOf: url) else {
            fatalError("Failed to load \(fileName).json from bundle.")
        }

        let decoder = JSONDecoder()
        guard let stages = try? decoder.decode([Stage].self, from: data) else {
            fatalError("Failed to decode \(fileName).json from bundle.")
        }

        return stages
    }
}
