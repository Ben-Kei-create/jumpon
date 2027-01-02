import SwiftUI
import UIKit

/// ゲーム本体 - 高精度物理エンジン統合版
@MainActor
struct JumponGameView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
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
            ScrollView {
                VStack(spacing: 16) {
                    ViewThatFits(in: .horizontal) {
                        HStack { streakBadge; Spacer(); pauseButton }
                        VStack(spacing: 8) { streakBadge; pauseButton }
                    }
                    Text(physics.altitude.isFinite ? JumpProgress.heightLabel(physics.altitude) : "— m")
                        .font(.system(.largeTitle, design: .monospaced, weight: .thin))
                        .accessibilityLabel("現在の高度")
                        .accessibilityValue(physics.altitude.isFinite ? JumpProgress.heightLabel(physics.altitude) : "不明")
                    Text(paused ? "一時停止中" : message)
                        .font(.subheadline)
                        .foregroundStyle(.black.opacity(0.75))

                    Text("このステージの目標: 10 km").font(.caption)
                    ProgressView(value: JumpProgress(bestHeight: run.maxHeight).goalFraction)
                        .tint(.black)
                        .accessibilityLabel("このプレイの目標への進捗")
                    if physics.hasEscapedGravity {
                        Text("脱出速度に到達（モデル内）")
                            .font(.caption.bold())
                            .foregroundStyle(.yellow)
                            .padding(8)
                            .background(.black, in: RoundedRectangle(cornerRadius: 8))
                    }
                    playfield
                        .frame(height: dynamicTypeSize.isAccessibilitySize ? 132 : CGFloat(JumpPlayfieldLayout.panelHeight(availableHeight: Double(geometry.size.height))))
                }
                .padding(16)
                .frame(maxWidth: 540)
                .frame(maxWidth: .infinity)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 8) {
                    timingControls
                    Button(dynamicTypeSize.isAccessibilitySize ? "終了・記録" : "終了して記録を見る") { finish(.endedByPlayer) }
                        .accessibilityLabel("終了して記録を見る")
                        .accessibilityIdentifier("play.finish")
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                        .disabled(!run.isActive)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .frame(maxWidth: 540)
                .frame(maxWidth: .infinity)
                .background(.white)
            }
            .background(Color.white.ignoresSafeArea())
        }
        .onAppear {
            if run.start() {
                physics.resetRun()
                paused = scenePhase != .active
                timingFeedback = nil
                stickmanY = 0
                trampolineSink = 0
                readyFrame = 0
                message = "タイミングを見てタップ！"
            }
            if scenePhase == .active { startTimer() }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                paused = true
                stopTimer()
            }
            // Returning to the app never resumes the timing gauge without input.
        }
        .onDisappear {
            stopTimer()
            run.cancel()
        }
    }

    private var streakBadge: some View {
        StreakBadgeView(streak: streakManager.displayedCount,
                        temperature: streakManager.temperature, glowColor: streakManager.glowColor)
    }

    private var pauseButton: some View {
        Button {
            var transaction = Transaction(animation: nil)
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                paused.toggle()
                if paused { stopTimer() }
                else if scenePhase == .active { startTimer() }
            }
        } label: {
            Text(paused ? "再開" : "一時停止")
                .contentTransition(.identity)
        }
        .accessibilityIdentifier("play.pause")
        .disabled(!run.isActive || scenePhase != .active)
        .buttonStyle(.bordered)
        .controlSize(.large)
    }

    private var playfield: some View {
        GeometryReader { geometry in
            let groundY = CGFloat(JumpPlayfieldLayout.groundY(panelHeight: Double(geometry.size.height)))
            let sink = CGFloat(JumpPlayfieldLayout.displaySink(rawSink: Double(trampolineSink), panelHeight: Double(geometry.size.height)))
            let lift = min(max(stickmanY, 0), max(0, groundY - 55))
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color.black.opacity(0.025))
                Canvas { context, size in
                    let margin = min(40, size.width * 0.15)
                    var path = Path()
                    path.move(to: CGPoint(x: margin, y: groundY))
                    path.addQuadCurve(to: CGPoint(x: size.width - margin, y: groundY),
                                      control: CGPoint(x: size.width / 2, y: groundY + sink))
                    context.stroke(path, with: .color(.black), lineWidth: 3)
                }
                StickmanView()
                    .position(x: geometry.size.width / 2, y: groundY + sink * 0.5 - 27.5 - lift)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var timingControls: some View {
        VStack(spacing: 8) {
            if run.canJump {
                let timing = TapTiming.grade(fill: Double(trampolineSink))
                Text(paused ? "再開してからジャンプ" : timing.rawValue + " · " + timing.hint)
                    .font(.body.bold())
                TimingGaugeView(fill: Double(trampolineSink))
            } else if let timingFeedback {
                Text("判定: " + timingFeedback.rawValue).font(.body.bold())
            }
            Button(action: handleTap) {
                Text(run.canJump ? "ジャンプ" : "ジャンプ（受付終了）")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 48)
            }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .accessibilityIdentifier("play.jump")
                .disabled(!run.canJump || paused || scenePhase != .active)
                .accessibilityHint("タイミングゲージを見て押す")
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
