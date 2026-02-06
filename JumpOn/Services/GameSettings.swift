//
//  GameSettings.swift
//  JumpOn
//
//  Created by fumiswt on 2024/02/06.
//

import Foundation

class GameSettings: ObservableObject {
    @Published var unlockedAltitude: Int {
        didSet {
            UserDefaults.standard.set(unlockedAltitude, forKey: "unlockedAltitude")
        }
    }

    init() {
        self.unlockedAltitude = UserDefaults.standard.integer(forKey: "unlockedAltitude")
        // Initialize with a default value if not set, e.g., 0
        if self.unlockedAltitude == 0 {
            // Set an initial unlocked altitude, for example, to unlock the first stage
            UserDefaults.standard.set(0, forKey: "unlockedAltitude")
            self.unlockedAltitude = 0
        }
    }
    
    func unlockNextAltitude(newAltitude: Int) {
        if newAltitude > unlockedAltitude {
            unlockedAltitude = newAltitude
        }
    }
}
