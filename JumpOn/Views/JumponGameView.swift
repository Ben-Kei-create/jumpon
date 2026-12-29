import SwiftUI

/// ゲーム本体 - 高精度物理エンジン統合版
@MainActor
struct JumponGameView: View {
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject var streakManager: StreakManager
    @ObservedObject var observatory: ObservatoryViewModel
    @StateObject private var physics = EnhancedPhysicsEngine()
    
    @State private var stickmanY: CGFloat = 0
    @State private var trampolineSink: CGFloat = 0
    @State private var message = "FALLING..."
    @State private var run = JumpRun()
    @State private var timerToken = UUID()
    @State private var readyFrame = 0
    @State private var timer: Timer?
    
    let trampolineY: CGFloat = 500
    var onGameEnd: (JumpRun.Result) -> Void
    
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
                
                // 理想化したモデルでの脱出速度への到達（ゲーム上の参考表示）
                if physics.hasEscapedGravity {
                    Text("脱出速度に到達（モデル内）")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.yellow)
                        .padding(8)
                        .background(Color.black.opacity(0.8))
                        .cornerRadius(8)
                }
                
                Text("このステージの目標: 10 km")
                    .font(.caption)
                    .foregroundStyle(.black.opacity(0.7))
                Spacer()
                Button("終了して記録を見る") { finish(.endedByPlayer) }
                    .buttonStyle(.borderedProminent)
                    .padding(.bottom, 24)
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
            if scenePhase == .active && run.isActive { handleTap() }
        }
        .onAppear {
            if run.start() {
                physics.resetRun()
                stickmanY = trampolineY
                trampolineSink = 0
                readyFrame = 0
                message = "タイミングを見てタップ！"
            }
            if scenePhase == .active { startTimer() }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { startTimer() }
            else { stopTimer() }
        }
        .onDisappear {
            stopTimer()
            run.cancel()
        }
    }

    private func startTimer() {
        guard run.isActive, timer == nil else { return }
        physics.resetClock()
        let token = UUID()
        timerToken = token
        timer = Timer.scheduledTimer(withTimeInterval: 1.0/60.0, repeats: true) { _ in
            Task { @MainActor in
                guard timerToken == token, run.isActive, scenePhase == .active else { return }
                physics.update()
                updateVisuals()
                run.observe(height: physics.altitude, reachedEscapeSpeed: physics.hasEscapedGravity)
                if let outcome = run.automaticOutcome(isGrounded: physics.isGrounded) {
                    finish(outcome)
                }
            }
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
        timerToken = UUID()
    }

    func handleTap() {
        if run.canJump && physics.isGrounded {
            // タイミング判定
            if trampolineSink > 80 {
                message = "PERFECT JUMP!"
                guard run.registerJump() else { return }
                physics.jump(power: 1000)
            } else if trampolineSink > 20 {
                message = "GOOD"
                guard run.registerJump() else { return }
                physics.jump(power: 500)
            } else {
                message = "MISS..."
                finish(.missedTap)
                return
            }
            
            // トランポリン反発アニメーション
            withAnimation(.spring()) { trampolineSink = 0 }
        }
    }
    
    func updateVisuals() {
        // 棒人間の位置を物理エンジンと同期
        let visualAltitude = min(physics.altitude, 1000)  // 表示用に制限
        stickmanY = trampolineY - CGFloat(visualAltitude) * 0.5
        
        // 地面接地時のトランポリン沈み込み
        if run.canJump && physics.isGrounded {
            // 画面演出だけの周期ゲージ。バックグラウンド中は進めない。
            readyFrame = (readyFrame + 1) % 120
            let progress = Double(readyFrame) / 120
            trampolineSink = CGFloat(100 * (1 - abs(2 * progress - 1)))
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
    
    private func finish(_ outcome: JumpRun.Outcome) {
        guard let result = run.finish(outcome) else { return }
        stopTimer()
        message = "GAME OVER"
        onGameEnd(result)
    }
}

#Preview {
    JumponGameView(
        streakManager: StreakManager(),
        observatory: ObservatoryViewModel()
    ) { result in
        print("Game ended with height: \(result.maxHeight)")
    }
}
