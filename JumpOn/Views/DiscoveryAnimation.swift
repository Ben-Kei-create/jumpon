import SwiftUI

/// 新発見アニメーション
struct DiscoveryAnimation: View {
    let landmark: Landmark
    @State private var scale: CGFloat = 0.5
    @State private var opacity: Double = 0
    @Binding var isPresented: Bool
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()
                .onTapGesture {
                    isPresented = false
                }
            
            VStack(spacing: 20) {
                // アイコン
                Image(systemName: landmark.icon)
                    .font(.system(size: 80))
                    .foregroundStyle(.yellow)
                    .scaleEffect(scale)
                
                // 新発見！
                Text("新発見！")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(.white)
                
                // ランドマーク名
                Text(landmark.name)
                    .font(.system(size: 24, weight: .light))
                    .foregroundColor(.white)
                
                // 説明
                Text(landmark.description)
                    .font(.system(size: 14, weight: .light))
                    .foregroundColor(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                
                // カテゴリ
                Text(landmark.category.rawValue)
                    .font(.system(size: 12, weight: .thin))
                    .foregroundColor(.white.opacity(0.6))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 4)
                    .overlay(
                        Capsule()
                            .stroke(Color.white.opacity(0.3), lineWidth: 1)
                    )
                
                // 続けるボタン
                Button(action: {
                    isPresented = false
                }) {
                    Text("続ける")
                        .font(.system(size: 16, weight: .light))
                        .foregroundColor(.black)
                        .frame(width: 200, height: 50)
                        .background(Color.white)
                        .overlay(
                            Rectangle()
                                .stroke(Color.black, lineWidth: 1)
                        )
                }
                .padding(.top, 20)
            }
            .opacity(opacity)
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.6)) {
                scale = 1.2
                opacity = 1.0
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                withAnimation(.spring(response: 0.3)) {
                    scale = 1.0
                }
            }
        }
    }
}

#Preview {
    DiscoveryAnimation(
        landmark: Landmark(
            id: "fujisan",
            name: "富士山",
            altitude: 3776,
            description: "日本最高峰",
            icon: "mountain.2.fill",
            category: .earth
        ),
        isPresented: .constant(true)
    )
}
