import SwiftUI

/// ノード間を繋ぐ「頼りない点線」- Canvas版（高パフォーマンス）
struct DottedLineView: View {
    let height: CGFloat
    
    var body: some View {
        Canvas { context, size in
            // 垂直の点線を描画
            var path = Path()
            path.move(to: CGPoint(x: size.width / 2, y: 0))
            path.addLine(to: CGPoint(x: size.width / 2, y: size.height))
            
            context.stroke(
                path,
                with: .color(.black.opacity(0.6)),
                style: StrokeStyle(
                    lineWidth: 1,
                    lineCap: .round,
                    dash: [4, 6]
                )
            )
        }
        .frame(width: 10, height: height)
    }
}

/// アニメーション付き点線（流れる効果）
struct AnimatedDottedLineView: View {
    let height: CGFloat
    @State private var dashPhase: CGFloat = 0
    
    var body: some View {
        Canvas { context, size in
            var path = Path()
            path.move(to: CGPoint(x: size.width / 2, y: 0))
            path.addLine(to: CGPoint(x: size.width / 2, y: size.height))
            
            context.stroke(
                path,
                with: .color(.black.opacity(0.6)),
                style: StrokeStyle(
                    lineWidth: 1,
                    lineCap: .round,
                    dash: [4, 6],
                    dashPhase: dashPhase
                )
            )
        }
        .frame(width: 10, height: height)
        .onAppear {
            withAnimation(
                .linear(duration: 1.5)
                .repeatForever(autoreverses: false)
            ) {
                dashPhase = 10 // dash + gap の合計
            }
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        Text("Static")
        DottedLineView(height: 100)
        
        Text("Animated")
        AnimatedDottedLineView(height: 100)
    }
    .padding(50)
    .background(Color.white)
}
