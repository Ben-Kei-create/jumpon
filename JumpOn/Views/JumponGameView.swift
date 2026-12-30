import SwiftUI
import UIKit

/// ゲーム本体 - 高精度物理エンジン統合版
@MainActor
struct JumponGameView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("jumpon_timing_haptics_v1") private var hapticsEnabled = true
    @ObservedObject var streakManager: StreakManager
    @ObservedObject var observatory: ObservatoryViewModel
    @StateObject private var physics = EnhancedPhysicsEngine()
    
    @State private var stickmanY: CGFloat = 0
    @State private var trampolineSink: CGFloat = 0
    @State private var message = "落下中"
    @State private var run = JumpRun()
    @State private var timerToken = UUID()
    @State private var readyFrame = 0
    @State private var timer: Timer?
    @State private var paused = false
    @State private var timingFeedback: TapTiming?
    
    var onGameEnd: (JumpRun.Result) -> Void
    
    var body: some View {
        GeometryReader { geometry in
            let trampolineY = max(80, geometry.size.height * 0.52)
        ZStack {
            Color.white.ignoresSafeArea()
            
            // 宇宙背景放射（1光年以上で表示）
            CosmicMicrowaveBackgroundView(altitude: physics.altitude)
            
            // 高度表示
            VStack {
                // ストリークバッジ
                HStack {
                    StreakBadgeView(
                        streak: streakManager.displayedCount,
                        temperature: streakManager.temperature,
                        glowColor: streakManager.glowColor
                    )
                    Spacer()
                }
                .padding()
                
                Text(physics.altitude.isFinite ? String(format: "%.0f m", physics.altitude) : "— m")
                    .font(.system(.largeTitle, design: .monospaced, weight: .thin))
                
                Text(paused ? "一時停止中" : message)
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
                if run.canJump {
                    let timing = TapTiming.grade(fill: Double(trampolineSink))
                    VStack(spacing: 6) {
                        Text(timing.rawValue + " · " + timing.hint)
                            .font(.caption.bold())
                        ProgressView(value: Double(trampolineSink) / 100)
                            .tint(.black)
                            .accessibilityLabel("タイミング")
                            .accessibilityValue(timing.rawValue)
                        Button("ジャンプ") { handleTap() }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.large)
                            .disabled(paused || scenePhase != .active)
                            .accessibilityHint("タイミングゲージを見て押す")
                    }
                    .padding()
                } else {
                    if let timingFeedback {
                        Text("判定: " + timingFeedback.rawValue).font(.caption.bold())
                    }
                    Button("ジャンプ（受付終了）") {}
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                        .disabled(true)
                }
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
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            
            // 棒人間
            StickmanView()
                .position(x: geometry.size.width / 2, y: trampolineY - 30 - min(max(stickmanY, 0), trampolineY * 0.8))
                .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        }
        .overlay(alignment: .topTrailing) {
            Button(paused ? "再開" : "一時停止") {
                paused.toggle()
                if paused { stopTimer() }
                else if scenePhase == .active { startTimer() }
            }
            .disabled(!run.isActive)
            .buttonStyle(.bordered)
            .padding()
        }
        .onAppear {
            if run.start() {
                physics.resetRun()
                paused = false
                timingFeedback = nil
                stickmanY = 0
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
        guard run.isActive, !paused, timer == nil else { return }
        physics.resetClock()
        let token = UUID()
        timerToken = token
        timer = Timer.scheduledTimer(withTimeInterval: 1.0/60.0, repeats: true) { _ in
            Task { @MainActor in
                guard timerToken == token, run.isActive, !paused, scenePhase == .active else { return }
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
        if !paused && scenePhase == .active && run.canJump && physics.isGrounded {
            // ゲージと完全に同じ判定を用いる。
            let timing = TapTiming.grade(fill: Double(trampolineSink))
            timingFeedback = timing
            run.recordTiming(timing)
            if hapticsEnabled {
                let generator = UINotificationFeedbackGenerator()
                switch timing {
                case .perfect: generator.notificationOccurred(.success)
                case .good: generator.notificationOccurred(.warning)
                case .miss: generator.notificationOccurred(.error)
                }
            }
            if timing == .perfect {
                message = "PERFECT JUMP!"
                guard run.registerJump() else { return }
                physics.jump(power: 1000)
            } else if timing == .good {
                message = "GOOD"
                guard run.registerJump() else { return }
                physics.jump(power: 500)
            } else {
                message = "MISS..."
                finish(.missedTap)
                return
            }
            
            // トランポリン反発アニメーション
            if reduceMotion { trampolineSink = 0 }
            else { withAnimation(.spring()) { trampolineSink = 0 } }
        }
    }
    
    func updateVisuals() {
        // 棒人間の位置を物理エンジンと同期
        let visualAltitude = physics.altitude.isFinite ? min(max(physics.altitude, 0), 1000) : 0  // 表示用に制限
        stickmanY = CGFloat(visualAltitude) * 0.5
        
        // 地面接地時のトランポリン沈み込み
        if run.canJump && physics.isGrounded {
            // 画面演出だけの周期ゲージ。バックグラウンド中は進めない。
            readyFrame = (readyFrame + 1) % 120
            let progress = Double(readyFrame) / 120
            trampolineSink = CGFloat(TapTiming.gaugeFill(phase: progress))
        }
        
        // メッセージ更新
        if !physics.isGrounded {
            if physics.velocity > 0 {
                message = "上昇中"
            } else {
                message = "落下中"
            }
        }
    }
    
    private func finish(_ outcome: JumpRun.Outcome) {
        guard let result = run.finish(outcome) else { return }
        stopTimer()
        message = "プレイ終了"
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
