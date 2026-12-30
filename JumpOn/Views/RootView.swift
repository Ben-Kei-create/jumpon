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
    @State private var newBest = false
    @State private var gameState: GameState = .map
    @State private var runResult: JumpRun.Result?
    @State private var runID = UUID()
    @State private var discoveredLandmark: Landmark?
    @State private var showDiscovery = false
    @State private var showObservatory = false
    
    var body: some View {
        ZStack {
            switch gameState {
            case .map:
                SkyMapView(bestHeight: bestHeight, streakDays: streakManager.count, onStartGame: {
                    startRun()
                })
                .transition(.opacity)
                .overlay(alignment: .topTrailing) {
                    // 図鑑ボタン
                    Button(action: {
                        showObservatory = true
                    }) {
                        Image(systemName: "book.fill")
                            .font(.system(size: 20))
                            .foregroundColor(.black)
                            .frame(width: 44, height: 44)
                    }
                    .padding()
                }
                
            case .playing:
                JumponGameView(
                    streakManager: streakManager,
                    observatory: observatory,
                    onGameEnd: { result in
                        guard gameState == .playing, runResult == nil else { return }
                        runResult = result
                        var progress = JumpProgress(bestHeight: bestHeight)
                        newBest = progress.record(height: result.maxHeight)
                        if newBest { bestHeight = progress.bestHeight }
                        if result.maxHeight > 0 {
                            streakManager.checkWeeklyFreezeReset()
                            streakManager.checkDailyStreak()
                        }
                        
                        // ランドマーク発見チェック
                        if let landmark = observatory.checkDiscovery(currentAltitude: result.maxHeight) {
                            discoveredLandmark = landmark
                            showDiscovery = true
                        } else {
                            withAnimation {
                                gameState = .result
                            }
                        }
                    }
                )
                .id(runID)
                .transition(.opacity)
                
            case .result:
                if let result = runResult {
                    let commentData = HeightCommentDatabase.shared.getComment(for: result.maxHeight)
                    ResultScreen(
                        height: result.maxHeight,
                        label: commentData.label,
                        comment: commentData.comment,
                        reachedEscapeSpeed: result.reachedEscapeSpeed,
                        outcome: result.outcome,
                        newBest: newBest,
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
        .fullScreenCover(isPresented: $showDiscovery, onDismiss: {
            discoveredLandmark = nil
            if runResult != nil { gameState = .result }
        }) {
            if let landmark = discoveredLandmark {
                DiscoveryAnimation(landmark: landmark, isPresented: $showDiscovery)
            }
        }
        .preferredColorScheme(.light)
    }

    private func startRun() {
        newBest = false
        runResult = nil
        discoveredLandmark = nil
        showDiscovery = false
        runID = UUID()
        gameState = .playing
    }
}

#Preview {
    RootView()
}
