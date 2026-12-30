//
//  Stage.swift
//  JumpOn
//
//  Created by fumiswt on 2024/02/06.
//

import Foundation

// MARK: - StagesData
struct StagesData: Codable {
    let stages: [Stage]
    let resultLines: [CommentBand] // Assuming CommentBand is already defined elsewhere or will be defined
}

// MARK: - Stage
struct Stage: Codable, Identifiable, Hashable {
    let id: Int
    let height: String
    let heightMeters: Double
    let label: String
    let commentary: String
    let resultBand: String

    enum CodingKeys: String, CodingKey {
        case id, height, heightMeters, label, commentary, resultBand
    }
    
    var requiredAltitude: Double {
        return heightMeters
    }
}

// MARK: - StageInfo
struct StageInfo: Identifiable, Hashable {
    let id: Int
    // Add other relevant info if needed
}

// MARK: - PlayResultInfo
struct PlayResultInfo: Identifiable, Hashable {
    let id = UUID() // Unique ID for NavigationStack
    let stageInfo: StageInfo
    let score: Int
}
