import SwiftUI

/// ゲーム本体 - トランポリン機構
struct JumponGameView: View {
    @State private var stickmanY: CGFloat = 0       // 棒人間の高さ
    @State private var trampolineSink: CGFloat = 0 // トランポリンの沈み込み
    @State private var isJumping = false           // 跳躍中フラグ
    @State private var message = "FALLING..."      // シュールなメッセージ
    @State private var currentHeight: Double = 0   // 現在の高度（m）
    @State private var maxHeight: Double = 0       // 最大到達高度
    @State private var gameEnded = false           // ゲーム終了フラグ
    
    let trampolineY: CGFloat = 500                 // トランポリンの基本位置
    var onGameEnd: (Double) -> Void                // ゲーム終了コールバック
    
    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea() // 徹底した白
            
            // 高度表示
            VStack {
                Text("\(Int(currentHeight)) m")
                    .font(.system(.largeTitle, design: .monospaced, weight: .thin))
                Text(message)
                    .font(.system(size: 12, weight: .light))
                    .foregroundColor(.black.opacity(0.6))
                Spacer()
            }
            .padding(.top, 50)

            // トランポリン (Canvasで動的に描画)
            Canvas { context, size in
                var path = Path()
                path.move(to: CGPoint(x: 50, y: trampolineY))
                // ベジエ曲線で「沈み」を表現
                path.addQuadCurve(
                    to: CGPoint(x: size.width - 50, y: trampolineY),
                    control: CGPoint(x: size.width / 2, y: trampolineY + trampolineSink)
                )
                context.stroke(path, with: .color(.black), lineWidth: 3)
            }

            // 棒人間
            StickmanView()
                .offset(y: stickmanY - 30) // 足元を基準に
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if !gameEnded {
                handleTap()
            }
        }
        .onAppear {
            startGame()
        }
    }

    // ゲーム開始：ゆっくり落下
    func startGame() {
        withAnimation(.easeIn(duration: 2.0)) {
            stickmanY = trampolineY
        }
        
        // 接触に合わせてトランポリンを沈ませる（タメ）
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            withAnimation(.interpolatingSpring(stiffness: 50, damping: 5)) {
                trampolineSink = 100 // ぐにゃっと沈む
            }
        }
    }

    func handleTap() {
        // トランポリンが沈んでいる間にタップしたか？
        if trampolineSink > 80 {
            message = "PERFECT JUMP!"
            jump(power: 800)
        } else if trampolineSink > 20 {
            message = "GOOD"
            jump(power: 400)
        } else {
            message = "MISS..."
            withAnimation(.spring()) {
                trampolineSink = 0
            }
        }
    }

    func jump(power: CGFloat) {
        // 反発の瞬間：トランポリンが戻る
        withAnimation(.interactiveSpring(response: 0.2, dampingFraction: 0.5)) {
            trampolineSink = -20 // 反動で少し上に跳ねる
        }
        
        // 棒人間がぶっ飛ぶ
        withAnimation(.easeOut(duration: 1.5)) {
            stickmanY = -power
        }
        
        // 高度を更新
        currentHeight += Double(power)
        maxHeight = max(maxHeight, currentHeight)
        
        // 少し遅れてトランポリンが静止
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            withAnimation(.spring()) {
                trampolineSink = 0
            }
        }
        
        // 次の落下を準備（または終了）
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            if currentHeight < 10000 { // 10km未満なら続行
                resetForNextJump()
            } else {
                endGame()
            }
        }
    }
    
    func resetForNextJump() {
        message = "FALLING..."
        withAnimation(.easeIn(duration: 2.0)) {
            stickmanY = trampolineY
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            withAnimation(.interpolatingSpring(stiffness: 50, damping: 5)) {
                trampolineSink = 100
            }
        }
    }
    
    func endGame() {
        gameEnded = true
        message = "GAME OVER"
        onGameEnd(maxHeight)
    }
}

#Preview {
    JumponGameView { height in
        print("Game ended with height: \(height)")
    }
}
