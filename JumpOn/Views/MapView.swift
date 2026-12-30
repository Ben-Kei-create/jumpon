//
//  MapView.swift
//  JumpOn
//
//  Created by fumiswt on 2024/02/06.
//

import SwiftUI

struct MapView: View {
    @EnvironmentObject var gameSettings: GameSettings
    @State private var stages: [Stage] = []
    @State private var loadFailed = false

    var body: some View {
        NavigationStack {
            List(stages) { stage in
                NavigationLink(value: StageInfo(id: stage.id)) {
                    HStack {
                        Text(stage.label) // Use stage.label instead of stage.name
                        Spacer()
                        if stage.requiredAltitude <= Double(gameSettings.unlockedAltitude) {
                            Image(systemName: "lock.open.fill")
                                .foregroundColor(.black) // Unlocked: black
                        } else {
                            Image(systemName: "lock.fill")
                                .foregroundColor(.gray) // Locked: gray
                        }
                    }
                    .foregroundColor(stage.requiredAltitude <= Double(gameSettings.unlockedAltitude) ? .black : .gray) // Apply color to the whole row
                }
                .disabled(stage.requiredAltitude > Double(gameSettings.unlockedAltitude))
            }
            .navigationDestination(for: StageInfo.self) { stageInfo in
                PlayView(stageInfo: stageInfo)
            }
            .overlay {
                if loadFailed { ContentUnavailableView("ステージを読み込めません", systemImage: "exclamationmark.triangle", description: Text("アプリのデータを確認してください。")) }
            }
            .navigationTitle("ステージ選択")
        }
        .onAppear {
            if let data = StageDataLoader.loadStagesData(from: "Stages") {
                stages = data.stages
                loadFailed = false
            } else {
                stages = []
                loadFailed = true
            }
        }
    }
}

struct MapView_Previews: PreviewProvider {
    static var previews: some View {
        MapView()
            .environmentObject(GameSettings())
    }
}
