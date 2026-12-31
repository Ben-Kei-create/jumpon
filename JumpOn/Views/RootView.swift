import SwiftUI

/// ゲーム全体の状態管理
enum GameState {
    case map        // マップ画面
    case playing    // ゲームプレイ中
    case result     // リザルト画面
}

/// ルートビュー - 画面遷移を管理
struct RootView: View {
    @StateObject private var streakManager = StreakManager()
    @StateObject private var observatory = ObservatoryViewModel()
    
    @AppStorage("jumpon_best_height_v1") private var bestHeight = 0.0
    @AppStorage("jumpon_recent_history_v1") private var historyData = Data()
    @State private var showHistory = false
    private var history: JumpHistory {
        (try? JSONDecoder().decode(JumpHistory.self, from: historyData)) ?? JumpHistory()
    }
    @State private var newBest = false
    @State private var bestImprovement: Double?
    @State private var gameState: GameState = .map
    @State private var runResult: JumpRun.Result?
    @State private var resultComment = ("プレイ記録", "今回の記録を確認しましょう。")
    @State private var runID = UUID()
    @State private var discoveries: [Landmark] = []
    @State private var showHelp = false
    @State private var showObservatory = false
    
    var body: some View {
        ZStack {
            switch gameState {
            case .map:
                SkyMapView(bestHeight: bestHeight, streakDays: streakManager.displayedCount, onStartGame: {
                    startRun()
                }, onHelp: { showHelp = true }, onObservatory: { showObservatory = true }, onHistory: { showHistory = true })
                .transition(.opacity)

            case .playing:
                JumponGameView(
                    streakManager: streakManager,
                    observatory: observatory,
                    onGameEnd: { result in
                        guard gameState == .playing, runResult == nil else { return }
                        runResult = result
                        let comment = HeightCommentDatabase.shared.getComment(for: result.maxHeight)
                        resultComment = (comment.label, comment.comment)
                        var progress = JumpProgress(bestHeight: bestHeight)
                        bestImprovement = progress.improvement(for: result.maxHeight)
                        newBest = progress.record(height: result.maxHeight)
                        if newBest { bestHeight = progress.bestHeight }
                        if result.maxHeight > 0 {
                            streakManager.recordPlay()
                        }
                        
                        var updatedHistory = history
                        updatedHistory.record(id: runID, date: Date(), result: result)
                        if let encoded = try? JSONEncoder().encode(updatedHistory) { historyData = encoded }
                        discoveries = observatory.recordRun(maxHeight: result.maxHeight)
                        withAnimation { gameState = .result }
                    }
                )
                .id(runID)
                .transition(.opacity)
                
            case .result:
                if let result = runResult {
                    ResultScreen(
                        height: result.maxHeight,
                        label: resultComment.0,
                        comment: resultComment.1,
                        reachedEscapeSpeed: result.reachedEscapeSpeed,
                        outcome: result.outcome,
                        newBest: newBest,
                        discoveries: discoveries,
                        timing: result.timing,
                        bestHeight: bestHeight,
                        bestImprovement: bestImprovement,
                        onRetry: {
                            withAnimation {
                                startRun()
                            }
                        },
                        onMap: {
                            withAnimation {
                                gameState = .map
                            }
                        }
                    )
                    .transition(.opacity)
                } else { Button("マップへ戻る") { gameState = .map } }
            }
        }
        .animation(.easeInOut(duration: 0.3), value: gameState)
        .sheet(isPresented: $showObservatory) {
            ObservatoryView(observatory: observatory)
        }
        .sheet(isPresented: $showHelp) { JumpHelpView() }
        .sheet(isPresented: $showHistory) {
            JumpHistoryView(history: history) {
                var cleared = history
                cleared.clear()
                if let encoded = try? JSONEncoder().encode(cleared) { historyData = encoded }
            }
        }
        .tint(.black)
        .preferredColorScheme(.light)
    }

    private func startRun() {
        newBest = false
        bestImprovement = nil
        runResult = nil
        discoveries = []
        runID = UUID()
        gameState = .playing
    }
}

#Preview {
    RootView()
}
