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
    @State private var finalHeight: Double = 0
    @State private var hasEscapedGravity: Bool = false  // 第一宇宙速度フラグ
    @State private var discoveredLandmark: Landmark?
    @State private var showDiscovery = false
    @State private var showObservatory = false
    
    var body: some View {
        ZStack {
            switch gameState {
            case .map:
                SkyMapView(onStartGame: {
                    gameState = .playing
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
                    onGameEnd: { height in
                        finalHeight = height
                        
                        // ランドマーク発見チェック
                        if let landmark = observatory.checkDiscovery(currentAltitude: height) {
                            discoveredLandmark = landmark
                            showDiscovery = true
                        } else {
                            withAnimation {
                                gameState = .result
                            }
                        }
                    }
                )
                .transition(.opacity)
                
            case .result:
                let commentData = HeightCommentDatabase.shared.getComment(for: finalHeight)
                ResultScreen(
                    height: finalHeight,
                    label: commentData.label,
                    comment: commentData.comment,
                    hasEscapedGravity: hasEscapedGravity,
                    onRetry: {
                        withAnimation {
                            gameState = .playing
                        }
                    },
                    onMap: {
                        withAnimation {
                            gameState = .map
                        }
                    }
                )
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: gameState)
        .sheet(isPresented: $showObservatory) {
            ObservatoryView(observatory: observatory)
        }
        .fullScreenCover(isPresented: $showDiscovery) {
            if let landmark = discoveredLandmark {
                DiscoveryAnimation(landmark: landmark, isPresented: $showDiscovery)
                    .onDisappear {
                        withAnimation {
                            gameState = .result
                        }
                    }
            }
        }
        .onAppear {
            // ストリークチェック
            streakManager.checkDailyStreak()
            streakManager.checkWeeklyFreezeReset()
        }
    }
}

#Preview {
    RootView()
}
