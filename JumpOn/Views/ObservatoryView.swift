import SwiftUI

/// 観測所（図鑑）画面
struct ObservatoryView: View {
    @ObservedObject var observatory: ObservatoryViewModel
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.white.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 20) {
                        // 進捗率
                        progressSection
                        
                        // カテゴリ別ランドマーク
                        ForEach(Landmark.Category.allCases, id: \.self) { category in
                            categorySection(category)
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("観測所")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("閉じる") {
                        dismiss()
                    }
                    .foregroundColor(.black)
                }
            }
        }
    }
    
    // MARK: - Progress Section
    
    private var progressSection: some View {
        VStack(spacing: 12) {
            Text("このステージの図鑑完成度")
                .font(.system(size: 14, weight: .light))
                .foregroundColor(.black.opacity(0.6))
            
            Text(observatory.completionPercentage)
                .font(.system(size: 48, weight: .thin, design: .monospaced))
                .foregroundColor(.black)
            
            Text("\(observatory.discoveredCount) / \(Landmark.playableLandmarks.count) 発見")
                .font(.system(size: 12, weight: .light))
                .foregroundColor(.black.opacity(0.6))
            
            Text("ゲーム高度と実際の標高・距離は別の量です。10 kmより先は参考情報です。")
                .font(.caption)
                .foregroundStyle(.secondary)
            // プログレスバー
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(Color.black.opacity(0.1))
                        .frame(height: 4)
                    
                    Rectangle()
                        .fill(Color.black)
                        .frame(width: geometry.size.width * observatory.completionRate, height: 4)
                }
            }
            .frame(height: 4)
            .padding(.horizontal, 40)
        }
        .padding(.vertical, 20)
    }
    
    // MARK: - Category Section
    
    private func categorySection(_ category: Landmark.Category) -> some View {
        let landmarks = observatory.allLandmarks.filter { $0.category == category }
        
        return VStack(alignment: .leading, spacing: 12) {
            Text(category.rawValue)
                .font(.system(size: 16, weight: .light))
                .foregroundColor(.black)
                .padding(.horizontal, 4)
            
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150))], spacing: 16) {
                ForEach(landmarks) { landmark in
                    LandmarkCard(
                        landmark: landmark,
                        isDiscovered: observatory.isDiscovered(landmark.id)
                    )
                }
            }
        }
    }
}

// MARK: - Landmark Card

struct LandmarkCard: View {
    let landmark: Landmark
    let isDiscovered: Bool
    
    var body: some View {
        VStack(spacing: 8) {
            if isDiscovered || landmark.altitude > JumpProgress.stageGoal {
                Image(systemName: landmark.icon)
                    .font(.system(size: 40))
                    .foregroundColor(.black)
                
                Text(landmark.name)
                    .font(.system(size: 12, weight: .light))
                    .foregroundColor(.black)
                    .multilineTextAlignment(.center)
                
                Text(landmark.quantityLabel + " 約 " + formatAltitude(landmark.altitude))
                    .font(.system(size: 10, weight: .thin, design: .monospaced))
                    .foregroundColor(.black.opacity(0.6))
                Text(landmark.description)
                    .font(.caption)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                if landmark.altitude > JumpProgress.stageGoal {
                    Text("参考地点・範囲外").font(.caption2)
                }
            } else {
                Image(systemName: "questionmark")
                    .font(.system(size: 40))
                    .foregroundColor(.black.opacity(0.3))
                
                Text("到達条件： " + String(format: "%.0f m", landmark.altitude))
                    .font(.system(size: 12, weight: .light))
                    .foregroundColor(.black.opacity(0.3))
            }
        }
        .frame(maxWidth: .infinity, minHeight: 130)
        .padding(8)
        .accessibilityElement(children: .combine)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isDiscovered ? Color.black.opacity(0.05) : Color.black.opacity(0.02))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.black.opacity(isDiscovered ? 0.2 : 0.1), lineWidth: 1)
                )
        )
    }
    
    func formatAltitude(_ altitude: Double) -> String {
        if altitude >= 9.461e15 {  // 1光年以上
            let ly = altitude / 9.461e15
            return String(format: "%.1f 光年", ly)
        } else if altitude >= 1.496e11 {  // 1AU以上
            let au = altitude / 1.496e11
            return String(format: "%.1f AU", au)
        } else if altitude >= 1000 {
            let km = altitude / 1000
            return String(format: "%.0f km", km)
        } else {
            return String(format: "%.0f m", altitude)
        }
    }
}

#Preview {
    ObservatoryView(observatory: ObservatoryViewModel())
}
