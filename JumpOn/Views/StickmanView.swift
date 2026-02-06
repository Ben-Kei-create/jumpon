import SwiftUI

/// 棒人間ビュー - シュールな無表情の浮遊キャラクター
struct StickmanView: View {
    @State private var isFloating = false
    
    var body: some View {
        Canvas { context, size in
            let lineWidth: CGFloat = 1.5
            let centerX = size.width / 2
            let headRadius: CGFloat = 8
            
            // 頭 (丸)
            let headCenter = CGPoint(x: centerX, y: headRadius + 2)
            context.stroke(
                Path(ellipseIn: CGRect(
                    x: headCenter.x - headRadius,
                    y: headCenter.y - headRadius,
                    width: headRadius * 2,
                    height: headRadius * 2
                )),
                with: .color(.black),
                lineWidth: lineWidth
            )
            
            // 体 (縦線)
            let bodyTop = CGPoint(x: centerX, y: headCenter.y + headRadius)
            let bodyBottom = CGPoint(x: centerX, y: bodyTop.y + 20)
            var bodyPath = Path()
            bodyPath.move(to: bodyTop)
            bodyPath.addLine(to: bodyBottom)
            context.stroke(bodyPath, with: .color(.black), lineWidth: lineWidth)
            
            // 腕 (横線)
            let armY = bodyTop.y + 8
            var armPath = Path()
            armPath.move(to: CGPoint(x: centerX - 12, y: armY))
            armPath.addLine(to: CGPoint(x: centerX + 12, y: armY))
            context.stroke(armPath, with: .color(.black), lineWidth: lineWidth)
            
            // 脚 (ハの字)
            var legPath = Path()
            legPath.move(to: bodyBottom)
            legPath.addLine(to: CGPoint(x: centerX - 10, y: bodyBottom.y + 15))
            legPath.move(to: bodyBottom)
            legPath.addLine(to: CGPoint(x: centerX + 10, y: bodyBottom.y + 15))
            context.stroke(legPath, with: .color(.black), lineWidth: lineWidth)
        }
        .frame(width: 40, height: 55)
        .offset(y: isFloating ? -3 : 3)
        .animation(
            .easeInOut(duration: 1.5).repeatForever(autoreverses: true),
            value: isFloating
        )
        .onAppear {
            isFloating = true
        }
    }
}

#Preview {
    StickmanView()
        .padding(50)
        .background(Color.white)
}
