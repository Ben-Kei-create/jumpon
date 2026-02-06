import SwiftUI

/// 白い虚無のマップ - メインホーム画面
struct SkyMapView: View {
    // サンプルデータ（下から上への順序）
    let nodes = MapNode.sampleNodes
    
    // 仮のステータスデータ
    let totalAltitude: Int = 3776
    let streakDays: Int = 3
    
    // 現在地のノードインデックス（富士山頂 = インデックス2）
    let currentNodeIndex: Int = 2
    
    var body: some View {
        ZStack {
            // 純白背景
            Color.white
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // ステータスバー
                statusBar
                
                // マップエリア（縦スクロール）
                ScrollViewReader { proxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        mapContent
                            .padding(.vertical, 60)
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
            Text("累計高度")
                .font(.system(size: 10, weight: .thin))
            Text(formatAltitude(totalAltitude))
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
                    // ノード
                    MapNodeView(
                        node: node,
                        isCurrentPosition: index == currentNodeIndex
                    )
                    .id(node.id)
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
        Button(action: {
            // 今は何もしない（ハリボテ）
        }) {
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
        .padding(.bottom, 40)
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
