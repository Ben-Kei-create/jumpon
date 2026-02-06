import SwiftUI

/// ゲーム全体の状態管理
enum GameState {
    case map        // マップ画面
    case playing    // ゲームプレイ中
    case result     // リザルト画面
}

/// ルートビュー - 画面遷移を管理
struct RootView: View {
    @State private var gameState: GameState = .map
    @State private var finalHeight: Double = 0
    
    var body: some View {
        ZStack {
            switch gameState {
            case .map:
                SkyMapView(onStartGame: {
                    gameState = .playing
                })
                .transition(.opacity)
                
            case .playing:
                JumponGameView { height in
                    finalHeight = height
                    withAnimation {
                        gameState = .result
                    }
                }
                .transition(.opacity)
                
            case .result:
                let commentData = HeightCommentDatabase.shared.getComment(for: finalHeight)
                ResultScreen(
                    height: finalHeight,
                    label: commentData.label,
                    comment: commentData.comment,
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
    }
}

#Preview {
    RootView()
}
