import SwiftUI

/// ストリークバッジUI
struct StreakBadgeView: View {
    let streak: Int
    let temperature: Double
    let glowColor: Color
    
    
    var body: some View {
        HStack(spacing: 8) {
            // 炎アイコン
            Image(systemName: "flame.fill")
                .foregroundStyle(
                    .linearGradient(
                        colors: [.orange, .red],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            // ストリーク数
            Text("\(streak)")
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundColor(glowColor)
            
            // 温度はゲームの演出上の表示
            if streak > 0 {
                Text(String(format: "演出 %.0f K", temperature))
                    .font(.system(size: 10, weight: .light, design: .monospaced))
                    .foregroundColor(.black.opacity(0.6))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(.white)
                .shadow(color: glowColor.opacity(0.3), radius: 8)
                .overlay(
                    Capsule()
                        .stroke(Color.black, lineWidth: 1)
                )
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("連続記録 \(streak) 日")
    }
}

#Preview {
    VStack(spacing: 20) {
        StreakBadgeView(streak: 0, temperature: 300, glowColor: .red.opacity(0.3))
        StreakBadgeView(streak: 7, temperature: 370, glowColor: .red)
        StreakBadgeView(streak: 100, temperature: 1300, glowColor: .orange)
        StreakBadgeView(streak: 500, temperature: 5300, glowColor: .yellow)
    }
    .padding()
    .background(Color.white)
}
