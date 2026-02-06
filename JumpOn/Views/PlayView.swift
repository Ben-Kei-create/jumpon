//
//  PlayView.swift
//  JumpOn
//
//  Created by fumiswt on 2024/02/06.
//

import SwiftUI

struct PlayView: View {
    @EnvironmentObject var gameSettings: GameSettings
    let stageInfo: StageInfo
    
    // Simulate some play data
    @State private var gameScore: Int = 0
    @State private var playResultInfo: PlayResultInfo?
    
    var body: some View {
        VStack {
            Text("Playing Stage \(stageInfo.id)")
                .font(.largeTitle)
            Text("Score: \(gameScore)")
                .font(.title)
            
            Spacer()
            
            // Placeholder for actual gameplay
            Rectangle()
                .fill(Color.blue.opacity(0.5))
                .frame(width: 200, height: 200)
                .overlay(Text("Gameplay Area").foregroundColor(.white))
            
            Spacer()
            
            Button("Finish Stage") {
                // Simulate earning a score and unlocking next altitude
                gameScore = Int.random(in: 100...500)
                let newUnlockedAltitude = gameSettings.unlockedAltitude + 50 // Example: unlock 50 more altitude
                gameSettings.unlockNextAltitude(newAltitude: newUnlockedAltitude)
                
                // Set playResultInfo to trigger navigation
                playResultInfo = PlayResultInfo(stageInfo: stageInfo, score: gameScore)
            }
            .buttonStyle(.borderedProminent)
        }
        .navigationTitle("Stage \(stageInfo.id)")
        .navigationDestination(item: $playResultInfo) { resultInfo in
            ResultView(stageInfo: resultInfo.stageInfo, score: resultInfo.score)
        }
    }
}

struct PlayView_Previews: PreviewProvider {
    static var previews: some View {
        PlayView(stageInfo: StageInfo(id: 1))
            .environmentObject(GameSettings())
    }
}
