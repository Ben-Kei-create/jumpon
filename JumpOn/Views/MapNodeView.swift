import SwiftUI

/// 各到達点（ノード）の表示ビュー
struct MapNodeView: View {
    let node: MapNode
    let isCurrentPosition: Bool
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    private var lineWidth: CGFloat {
        node.isReached ? 1.5 : 1.0
    }
    
    private var strokeStyle: StrokeStyle {
        if node.isReached {
            return StrokeStyle(lineWidth: lineWidth)
        } else {
            // 未到達は点線
            return StrokeStyle(lineWidth: lineWidth, dash: [3, 3])
        }
    }
    
    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 16))
        return layout {
            // 棒人間（現在地の場合のみ）
            if isCurrentPosition {
                StickmanView()
            } else if !dynamicTypeSize.isAccessibilitySize {
                Color.clear
                    .frame(width: 40, height: 55)
            }
            
            // アイコン
            iconView
                .frame(width: 50, height: 50)
            
            // ラベル
            VStack(alignment: .leading, spacing: 2) {
                Text(node.name)
                    .font(.subheadline)
                    .foregroundColor(.black)
                
                if node.altitude > 0 {
                    Text(node.isPlayable ? "\(node.altitude) m" : "参考地点 • " + formatAltitude(node.altitude))
                        .font(.caption)
                        .foregroundColor(.black.opacity(0.72))
                }
            }
            
            if !dynamicTypeSize.isAccessibilitySize { Spacer() }
            if node.isReached { Image(systemName: "checkmark.circle.fill").foregroundStyle(.black) }
        }
    }
    
    // MARK: - アイコン描画
    @ViewBuilder
    private var iconView: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            
            switch node.iconType {
            case .ground:
                // 地面 - 水平な波線
                drawGround(context: context, size: size)
                
            case .tower:
                // 東京タワー - ギザギザの三角形
                drawTower(context: context, size: size)
                
            case .mountain:
                // 富士山 - シンプルな山形
                drawMountain(context: context, size: size)
                
            case .stratosphere:
                // 成層圏 - 波線の層
                drawStratosphere(context: context, size: size)
                
            case .moon:
                // 月 - ただの丸
                drawMoon(context: context, center: center)
            }
        }
    }
    
    // MARK: - 各アイコンの描画メソッド
    
    private func drawGround(context: GraphicsContext, size: CGSize) {
        var path = Path()
        let y = size.height * 0.6
        path.move(to: CGPoint(x: 5, y: y))
        path.addLine(to: CGPoint(x: size.width - 5, y: y))
        
        // 草のような短い線
        for x in stride(from: 10, to: size.width - 10, by: 8) {
            path.move(to: CGPoint(x: x, y: y))
            path.addLine(to: CGPoint(x: x - 2, y: y - 6))
        }
        
        context.stroke(path, with: .color(.black), style: strokeStyle)
    }
    
    private func drawTower(context: GraphicsContext, size: CGSize) {
        var path = Path()
        let centerX = size.width / 2
        
        // ギザギザの三角形（子供が描いたような）
        path.move(to: CGPoint(x: centerX, y: 5))
        path.addLine(to: CGPoint(x: centerX + 3, y: 15))
        path.addLine(to: CGPoint(x: centerX + 8, y: 15))
        path.addLine(to: CGPoint(x: centerX + 5, y: 25))
        path.addLine(to: CGPoint(x: centerX + 12, y: 25))
        path.addLine(to: CGPoint(x: centerX + 15, y: size.height - 5))
        path.addLine(to: CGPoint(x: centerX - 15, y: size.height - 5))
        path.addLine(to: CGPoint(x: centerX - 12, y: 25))
        path.addLine(to: CGPoint(x: centerX - 5, y: 25))
        path.addLine(to: CGPoint(x: centerX - 8, y: 15))
        path.addLine(to: CGPoint(x: centerX - 3, y: 15))
        path.closeSubpath()
        
        context.stroke(path, with: .color(.black), style: strokeStyle)
    }
    
    private func drawMountain(context: GraphicsContext, size: CGSize) {
        var path = Path()
        let centerX = size.width / 2
        
        // 富士山 - シンプルな三角形 + 雪冠
        path.move(to: CGPoint(x: centerX, y: 8))
        path.addLine(to: CGPoint(x: size.width - 5, y: size.height - 5))
        path.addLine(to: CGPoint(x: 5, y: size.height - 5))
        path.closeSubpath()
        
        context.stroke(path, with: .color(.black), style: strokeStyle)
        
        // 雪冠（小さな波線）
        var snowPath = Path()
        snowPath.move(to: CGPoint(x: centerX - 8, y: 18))
        snowPath.addQuadCurve(
            to: CGPoint(x: centerX + 8, y: 18),
            control: CGPoint(x: centerX, y: 22)
        )
        context.stroke(snowPath, with: .color(.black), style: strokeStyle)
    }
    
    private func drawStratosphere(context: GraphicsContext, size: CGSize) {
        // 成層圏 - 複数の波線
        for i in 0..<3 {
            var path = Path()
            let y = CGFloat(15 + i * 12)
            path.move(to: CGPoint(x: 8, y: y))
            path.addQuadCurve(
                to: CGPoint(x: size.width - 8, y: y),
                control: CGPoint(x: size.width / 2, y: y + (i % 2 == 0 ? 5 : -5))
            )
            context.stroke(path, with: .color(.black), style: strokeStyle)
        }
    }
    
    private func drawMoon(context: GraphicsContext, center: CGPoint) {
        // 月 - ただの丸
        let radius: CGFloat = 18
        let path = Path(ellipseIn: CGRect(
            x: center.x - radius,
            y: center.y - radius,
            width: radius * 2,
            height: radius * 2
        ))
        context.stroke(path, with: .color(.black), style: strokeStyle)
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
    VStack(spacing: 20) {
        ForEach(MapNode.sampleNodes) { node in
            MapNodeView(node: node, isCurrentPosition: node.name == "富士山頂")
        }
    }
    .padding()
    .background(Color.white)
}
