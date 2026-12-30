import SwiftUI

/// 白い虚無のマップ - メインホーム画面
struct SkyMapView: View {
    var bestHeight: Double = 0
    var streakDays: Int = 0
    private var progress: JumpProgress { JumpProgress(bestHeight: bestHeight) }
    private var nodes: [MapNode] { MapNode.nodes(bestHeight: progress.bestHeight) }
    private var currentNodeIndex: Int { nodes.lastIndex(where: { $0.isReached }) ?? 0 }

    // ゲーム開始コールバック
    var onStartGame: () -> Void = {}
    
    var body: some View {
        ZStack {
            // 純白背景
            Color.white
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // ステータスバー
                statusBar
                VStack(alignment: .leading, spacing: 6) {
                    Text("ステージ目標 10 km").font(.caption.weight(.semibold))
                    ProgressView(value: progress.goalFraction).tint(.black)
                        .accessibilityLabel("ステージ目標への進捗")
                    Text(progress.goalFraction >= 1 ? "目標達成！" : "次の目標まで " + formatAltitude(Int(max(0, JumpProgress.stageGoal - progress.bestHeight))))
                        .font(.caption).foregroundStyle(.black.opacity(0.6))
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 10)
                
                // マップエリア（縦スクロール）
                ScrollViewReader { proxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        mapContent.padding(.vertical, 60)
                    }
                    .onAppear {
                        // 現在地にスクロール
                        withAnimation {
                            proxy.scrollTo(nodes[currentNodeIndex].id, anchor: .center)
                        }
                    }
                }
                
                // 「飛ぶ」ボタン
                jumpButton
            }
            
        }
    }

    // MARK: - ステータスバー
    private var statusBar: some View {
        HStack {
            Text("最高高度")
                .font(.system(size: 10, weight: .thin))
            Text(formatAltitude(Int(min(progress.bestHeight, Double(Int32.max)))))
                .font(.system(size: 12, weight: .light))
            
            Spacer()
            
            Text("連続記録")
                .font(.system(size: 10, weight: .thin))
            Text("\(streakDays)日")
                .font(.system(size: 12, weight: .light))
        }
        .foregroundColor(.black)
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }
    
    // MARK: - マップコンテンツ
    private var mapContent: some View {
        VStack(spacing: 0) {
            // ノードを逆順（上から下 = 月→地面）で表示
            ForEach(Array(nodes.enumerated().reversed()), id: \.element.id) { index, node in
                VStack(spacing: 0) {
                    // ノード（棒人間はオーバーレイで別途描画）
                    MapNodeView(
                        node: node,
                        isCurrentPosition: index == currentNodeIndex
                    )
                    .id(node.id)
                    .accessibilityElement(children: .combine)
                    .accessibilityValue(Double(node.altitude) > JumpProgress.stageGoal ? "参考地点・現在のステージ範囲外" : (node.isReached ? "到達済み" : "未到達"))
                    .padding(.horizontal, 20)
                    
                    // 最後のノード以外は点線を表示
                    if index > 0 {
                        DottedLineView(height: 80)
                            .padding(.vertical, 20)
                    }
                }
            }
        }
    }
    
    // MARK: - 「飛ぶ」ボタン
    private var jumpButton: some View {
        Button(action: onStartGame) {
            Text("飛ぶ")
                .font(.system(size: 24, weight: .thin))
                .foregroundColor(.black)
                .frame(maxWidth: .infinity)
                .frame(height: 60)
                .overlay(
                    RoundedRectangle(cornerRadius: 0)
                        .stroke(Color.black, lineWidth: 1)
                )
        }
        .padding(.horizontal, 40)
        .padding(.bottom, 20)
    }
    
    // MARK: - ヘルパー
    private func formatAltitude(_ meters: Int) -> String {
        if meters >= 1_000_000 {
            return String(format: "%.0f km", Double(meters) / 1000)
        } else if meters >= 1000 {
            return String(format: "%.1f km", Double(meters) / 1000)
        } else {
            return "\(meters) m"
        }
    }
}

#Preview {
    SkyMapView()
}
