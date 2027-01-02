import SwiftUI

/// リザルト画面
struct ResultScreen: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let height: Double
    let label: String
    let comment: String
    let reachedEscapeSpeed: Bool
    let outcome: JumpRun.Outcome
    var newBest: Bool = false
    var discoveries: [Landmark] = []
    var timing: TapTiming? = nil
    var bestHeight: Double = 0
    var bestImprovement: Double? = nil
    var onRetry: () -> Void
    var onMap: () -> Void

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 24) {

                    // 到達高度
                    VStack(spacing: 8) {
                        Text("今回の最高高度").font(.subheadline)
                        Text(JumpProgress.heightLabel(height))
                            .font(.system(.largeTitle, design: .monospaced, weight: .medium))
                            .accessibilityIdentifier("result.height")
                        Text("高度帯： " + label)
                            .font(.caption)
                            .foregroundColor(.black.opacity(0.75))
                    }

                    Text(outcome.label).font(.headline).accessibilityIdentifier("result.outcome")
                    if let next = MapNode.nextMilestone(after: max(height, bestHeight)),
                       let remaining = next.remainingMeters(after: max(height, bestHeight)) {
                        Text("自己ベストから次の到達点：\(next.name)まで \(remaining) m")
                            .font(.headline)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                    } else {
                        Text("このステージの到達点をすべて達成").font(.headline)
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout())
                        layout {
                            Text("今回の目標達成率").font(.caption)
                            if !dynamicTypeSize.isAccessibilitySize { Spacer() }
                            Text(JumpProgress(bestHeight: height).goalPercentLabel)
                                .font(.subheadline.monospacedDigit().bold())
                                .accessibilityIdentifier("result.progressPercent")
                        }
                        ProgressView(value: JumpProgress(bestHeight: height).goalFraction)
                            .tint(.black)
                            .accessibilityHidden(true)
                        Text("自己ベスト： " + JumpProgress.heightLabel(max(height, bestHeight)))
                            .font(.subheadline.weight(.medium))
                    }
                    .padding()
                    .background(Color.black.opacity(0.04), in: RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal, 24)
                    if let timing {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("判定: " + timing.rawValue).font(.headline)
                            Text(timing.resultHint).font(.body)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 24)
                    } else {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("判定なし").font(.headline)
                            Text("今回はジャンプの判定を記録していません。もう一回遊ぶか、マップの遊び方で練習できます。")
                                .font(.body)
                                .accessibilityIdentifier("result.noTimingHint")
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 24)
                    }
                    if newBest {
                        Label("自己ベスト更新", systemImage: "trophy.fill")
                            .font(.headline)
                            .foregroundStyle(.black)
                            .accessibilityAddTraits(.isHeader)
                        if let bestImprovement {
                            Text("前回ベストより +" + String(format: "%.1f m", bestImprovement))
                                .font(.subheadline)
                        }
                    }
                    if !discoveries.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("新発見").font(.headline)
                            ForEach(discoveries) { landmark in
                                Label(landmark.name, systemImage: landmark.icon)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(Color.black.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
                        .padding(.horizontal, 24)
                    }
                    // 脱出速度の意味は理想化モデル内に限定する。
                    if reachedEscapeSpeed {
                        Text("モデル上の脱出速度に到達しました。実際の運動とは異なります。")
                            .font(.system(size: 18, weight: .light))
                            .foregroundColor(.yellow)
                            .padding(16)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.black.opacity(0.8))
                            )
                            .padding(.horizontal, 40)
                    }

                    // シュールな一言は科学情報と区別する
                    if timing != nil && height > 0 {
                        Text("ゲーム内コメント").font(.caption).foregroundStyle(.secondary)
                        Text(comment)
                            .font(.body)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    if dynamicTypeSize.isAccessibilitySize {
                        VStack(spacing: 8) {
                            mapButton
                            shareButton
                        }
                        .padding(.horizontal, 16)
                    }
                }
                .padding(.vertical, 24)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 10) {
                    Button(action: onRetry) {
                        Text("もう一回")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("result.retry")
                    if !dynamicTypeSize.isAccessibilitySize {
                        ViewThatFits(in: .horizontal) {
                            HStack { mapButton; shareButton }
                            VStack(spacing: 8) { mapButton; shareButton }
                        }
                    }
                }
                .padding(16)
                .frame(maxWidth: 540)
                .frame(maxWidth: .infinity)
                .background(.white)
            }
        }
    }

    private var mapButton: some View {
        Button(action: onMap) {
            Text("マップへ戻る")
                .frame(minHeight: 44)
        }
        .buttonStyle(.bordered)
        .accessibilityIdentifier("result.map")
    }

    private var shareButton: some View {
        ShareLink(item: JumpRun.Result(maxHeight: height, reachedEscapeSpeed: reachedEscapeSpeed,
                                       outcome: outcome, timing: timing).shareText) {
            Label("今回の結果を共有", systemImage: "square.and.arrow.up")
                .frame(minHeight: 44)
        }
        .buttonStyle(.bordered)
        .accessibilityIdentifier("result.share")
    }


}

#Preview {
    ResultScreen(
        height: 3776,
        label: "富士山頂",
        comment: "まあまあですね。",
        reachedEscapeSpeed: false,
        outcome: .landed,
        onRetry: {},
        onMap: {}
    )
}
