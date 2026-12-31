import SwiftUI

/// リザルト画面
struct ResultScreen: View {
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
                        Text(formatHeight(height))
                            .font(.system(size: 60, weight: .thin, design: .monospaced))
                        Text(label)
                            .font(.system(size: 12, weight: .light))
                            .foregroundColor(.black.opacity(0.6))
                    }

                    Text(outcome.label).font(.headline).accessibilityIdentifier("result.outcome")
                    if let next = MapNode.nextMilestone(after: max(height, bestHeight)) {
                        Text("次の到達点：\(next.name)（\(formatHeight(Double(next.altitude)))）")
                            .font(.headline)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                    } else {
                        Text("このステージの到達点をすべて達成").font(.headline)
                    }
                    if let timing {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("判定: " + timing.rawValue).font(.headline)
                            Text(timing.resultHint).font(.body)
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
                    Text("ゲーム内コメント").font(.caption).foregroundStyle(.secondary)
                    Text(comment)
                        .font(.system(size: 16, weight: .light))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                        .fixedSize(horizontal: false, vertical: true)

                    ShareLink(item: JumpRun.Result(maxHeight: height, reachedEscapeSpeed: reachedEscapeSpeed,
                                                    outcome: outcome, timing: timing).shareText) {
                        Label("今回の結果を共有", systemImage: "square.and.arrow.up")
                    }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("result.share")

                    // ボタン群
                    VStack(spacing: 16) {
                        Button(action: onRetry) {
                            Text("もう一回")
                                .font(.system(size: 18, weight: .thin))
                                .frame(width: 200, height: 50)
                                .overlay(
                                    Rectangle()
                                        .stroke(Color.black, lineWidth: 1)
                                )
                        }

                        .accessibilityIdentifier("result.retry")

                        Button(action: onMap) {
                            Text("マップへ戻る")
                                .font(.system(size: 12, weight: .light))
                                .foregroundColor(.black.opacity(0.6))
                        }
                        .accessibilityIdentifier("result.map")
                    }
                    .foregroundColor(.black)
                    .padding(.bottom, 24)
                }
                .padding(.top, 24)
            }
        }
    }

    func formatHeight(_ h: Double) -> String {
        if h >= 9_460_730_472_580_800 { // 1光年
            let ly = h / 9_460_730_472_580_800
            return String(format: "%.2f 光年", ly)
        } else if h >= 149_597_870_700 { // 1AU
            let au = h / 149_597_870_700
            return String(format: "%.2f AU", au)
        } else if h >= 1_000_000 { // 1000km
            let km = h / 1000
            return String(format: "%.0f km", km)
        } else if h >= 1000 {
            let km = h / 1000
            return String(format: "%.1f km", km)
        } else {
            return String(format: "%.0f m", h)
        }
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
