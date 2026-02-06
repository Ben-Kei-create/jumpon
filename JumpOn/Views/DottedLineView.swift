import SwiftUI

/// ノード間を繋ぐ「頼りない点線」
struct DottedLineView: View {
    let height: CGFloat
    
    var body: some View {
        Path { path in
            path.move(to: CGPoint(x: 0, y: 0))
            path.addLine(to: CGPoint(x: 0, y: height))
        }
        .stroke(
            Color.black,
            style: StrokeStyle(
                lineWidth: 1,
                lineCap: .round,
                dash: [4, 6]
            )
        )
        .frame(width: 1, height: height)
    }
}

#Preview {
    DottedLineView(height: 100)
        .padding(50)
        .background(Color.white)
}
