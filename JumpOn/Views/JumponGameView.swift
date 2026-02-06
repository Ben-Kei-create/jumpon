import SwiftUI

/// ゲーム本体 - 高精度物理エンジン統合版
struct JumponGameView: View {
    @ObservedObject var streakManager: StreakManager
    @ObservedObject var observatory: ObservatoryViewModel
    @StateObject private var physics = EnhancedPhysicsEngine()
    
    @State private var stickmanY: CGFloat = 0
    @State private var trampolineSink: CGFloat = 0
    @State private var message = "FALLING..."
    @State private var gameEnded = false
    @State private var maxHeight: Double = 0
    @State private var timer: Timer?
    
    let trampolineY: CGFloat = 500
    var onGameEnd: (Double) -> Void
    
    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()
            
            // 宇宙背景放射（1光年以上で表示）
            CosmicMicrowaveBackgroundView(altitude: physics.altitude)
            
            // 高度表示
            VStack {
                // ストリークバッジ
                HStack {
                    StreakBadgeView(
                        streak: streakManager.count,
                        temperature: streakManager.temperature,
                        glowColor: streakManager.glowColor
                    )
                    Spacer()
                }
                .padding()
                
                Text("\(Int(physics.altitude)) m")
                    .font(.system(.largeTitle, design: .monospaced, weight: .thin))
                
                Text(message)
                    .font(.system(size: 12, weight: .light))
                    .foregroundColor(.black.opacity(0.6))
                
                // デバッグ情報（第一宇宙速度）
                if physics.hasEscapedGravity {
                    Text("🚀 ESCAPE VELOCITY!")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.yellow)
                        .padding(8)
                        .background(Color.black.opacity(0.8))
                        .cornerRadius(8)
                }
                
                Spacer()
            }
            .padding(.top, 50)
            
            // トランポリン
            Canvas { context, size in
                var path = Path()
                path.move(to: CGPoint(x: 50, y: trampolineY))
                path.addQuadCurve(
                    to: CGPoint(x: size.width - 50, y: trampolineY),
                    control: CGPoint(x: size.width / 2, y: trampolineY + trampolineSink)
                )
                context.stroke(path, with: .color(.black), lineWidth: 3)
            }
            
            // 棒人間
            StickmanView()
                .offset(y: stickmanY - 30)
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
        .onDisappear {
            timer?.invalidate()
        }
    }
    
    func startGame() {
        // 物理エンジン初期化
        physics.altitude = 0
        physics.velocity = 0
        physics.isGrounded = true
        
        // 落下アニメーション
        withAnimation(.easeIn(duration: 2.0)) {
            stickmanY = trampolineY
        }
        
        // トランポリン沈み込み
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            withAnimation(.interpolatingSpring(stiffness: 50, damping: 5)) {
                trampolineSink = 100
            }
        }
        
        // 物理更新ループ
        timer = Timer.scheduledTimer(withTimeInterval: 1.0/60.0, repeats: true) { _ in
            physics.update()
            updateVisuals()
            
            // 最大高度更新
            maxHeight = max(maxHeight, physics.altitude)
            
            // ゲーム終了判定（10km到達）
            if physics.altitude >= 10000 && !gameEnded {
                endGame()
            }
        }
    }
    
    func handleTap() {
        if physics.isGrounded {
            // タイミング判定
            if trampolineSink > 80 {
                message = "PERFECT JUMP!"
                physics.jump(power: 1000)
            } else if trampolineSink > 20 {
                message = "GOOD"
                physics.jump(power: 500)
            } else {
                message = "MISS..."
                withAnimation(.spring()) {
                    trampolineSink = 0
                }
                return
            }
            
            // トランポリン反発アニメーション
            withAnimation(.interactiveSpring(response: 0.2, dampingFraction: 0.5)) {
                trampolineSink = -20
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                withAnimation(.spring()) {
                    trampolineSink = 0
                }
            }
        }
    }
    
    func updateVisuals() {
        // 棒人間の位置を物理エンジンと同期
        let screenHeight: CGFloat = 800
        let visualAltitude = min(physics.altitude, 1000)  // 表示用に制限
        stickmanY = trampolineY - CGFloat(visualAltitude) * 0.5
        
        // 地面接地時のトランポリン沈み込み
        if physics.isGrounded && trampolineSink < 80 {
            withAnimation(.interpolatingSpring(stiffness: 50, damping: 5)) {
                trampolineSink = 100
            }
        }
        
        // メッセージ更新
        if !physics.isGrounded {
            if physics.velocity > 0 {
                message = "ASCENDING..."
            } else {
                message = "FALLING..."
            }
        }
    }
    
    func endGame() {
        gameEnded = true
        timer?.invalidate()
        message = "GAME OVER"
        onGameEnd(maxHeight)
    }
}

#Preview {
    JumponGameView(
        streakManager: StreakManager(),
        observatory: ObservatoryViewModel()
    ) { height in
        print("Game ended with height: \(height)")
    }
}
