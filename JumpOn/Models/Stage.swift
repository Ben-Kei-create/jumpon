//
//  Stage.swift
//  JumpOn
//
//  Created by fumiswt on 2024/02/06.
//

import Foundation

// MARK: - Stage
struct Stage: Codable, Identifiable, Hashable {
    let id: Int
    let name: String
    let requiredAltitude: Int // To determine if a stage is unlocked

    enum CodingKeys: String, CodingKey {
        case id, name, requiredAltitude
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
