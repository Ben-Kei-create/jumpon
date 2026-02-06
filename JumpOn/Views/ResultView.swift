//
//  ResultView.swift
//  JumpOn
//
//  Created by fumiswt on 2024/02/06.
//

import SwiftUI

struct ResultView: View {
    let stageInfo: StageInfo
    let score: Int

    var body: some View {
        VStack {
            Text("Stage \(stageInfo.id) Completed!")
                .font(.largeTitle)
                .padding()

            Text("Your Score: \(score)")
                .font(.title2)
                .padding(.bottom, 20)

            // Add more result details here
            // e.g., high score, new unlocks, etc.

            Spacer()
        }
        .navigationTitle("Results")
    }
}

struct ResultView_Previews: PreviewProvider {
    static var previews: some View {
        ResultView(stageInfo: StageInfo(id: 1), score: 350)
    }
}
