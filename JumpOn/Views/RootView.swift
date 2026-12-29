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
                SkyMapView(onStartGame: {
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
        .onAppear {
            // ストリークチェック
            streakManager.checkDailyStreak()
            streakManager.checkWeeklyFreezeReset()
        }
    }

    private func startRun() {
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
