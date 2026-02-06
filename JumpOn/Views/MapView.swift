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

    var body: some View {
        NavigationStack {
            List(stages) { stage in
                NavigationLink(value: StageInfo(id: stage.id)) {
                    HStack {
                        Text(stage.name)
                        Spacer()
                        if stage.requiredAltitude <= gameSettings.unlockedAltitude {
                            Image(systemName: "lock.open.fill")
                                .foregroundColor(.green)
                        } else {
                            Image(systemName: "lock.fill")
                                .foregroundColor(.red)
                        }
                    }
                }
                .disabled(stage.requiredAltitude > gameSettings.unlockedAltitude)
            }
            .navigationDestination(for: StageInfo.self) { stageInfo in
                PlayView(stageInfo: stageInfo)
            }
            .navigationTitle("Select Stage")
        }
        .onAppear {
            stages = StageDataLoader.loadStages(from: "Stages")
        }
    }
}

struct MapView_Previews: PreviewProvider {
    static var previews: some View {
        MapView()
            .environmentObject(GameSettings())
    }
}
