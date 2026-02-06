import SwiftUI

/// 宇宙背景放射（CMB）- 2.7Kの微細な温度ゆらぎ
struct CosmicMicrowaveBackgroundView: View {
    let altitude: Double
    @State private var noiseOffset: CGFloat = 0
    
    var body: some View {
        Canvas { context, size in
            let gridSize = 20
            let cellWidth = size.width / CGFloat(gridSize)
            let cellHeight = size.height / CGFloat(gridSize)
            
            for i in 0..<gridSize {
                for j in 0..<gridSize {
                    let noise = perlinNoise(x: i, y: j, offset: noiseOffset)
                    let color = noiseToColor(noise)
                    
                    let rect = CGRect(
                        x: CGFloat(i) * cellWidth,
                        y: CGFloat(j) * cellHeight,
                        width: cellWidth,
                        height: cellHeight
                    )
                    
                    context.fill(Path(rect), with: .color(color))
                }
            }
        }
        .opacity(cmbOpacity)
        .onAppear {
            withAnimation(.linear(duration: 20).repeatForever(autoreverses: false)) {
                noiseOffset = 100
            }
        }
    }
    
    /// CMBの不透明度（1光年以上で徐々に濃くなる）
    var cmbOpacity: Double {
        if altitude >= 9.461e15 {  // 1光年以上
            return min(0.2, (altitude - 9.461e15) / 9.461e16)
        }
        return 0
    }
    
    /// 簡易パーリンノイズ
    func perlinNoise(x: Int, y: Int, offset: CGFloat) -> Double {
        let fx = Double(x) * 0.3 + Double(offset) * 0.01
        let fy = Double(y) * 0.3
        return (sin(fx) * cos(fy) + 1.0) / 2.0
    }
    
    /// 温度ゆらぎを色に変換（2.725K ± 0.0002K）
    func noiseToColor(_ value: Double) -> Color {
        // 微細な赤〜青のゆらぎ
        if value > 0.5 {
            return Color.red.opacity(0.03 * value)
        } else {
            return Color.blue.opacity(0.03 * (1.0 - value))
        }
    }
}

#Preview {
    ZStack {
        Color.white.ignoresSafeArea()
        CosmicMicrowaveBackgroundView(altitude: 1e16)
    }
}
