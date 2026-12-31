import SwiftUI

/// 観測所（図鑑）画面
struct ObservatoryView: View {
    @ObservedObject var observatory: ObservatoryViewModel
    @Environment(\.dismiss) var dismiss
    @State private var showReview = false
    @State private var filter: Observatory.CollectionFilter = .all
    @State private var order: Observatory.CollectionOrder = .altitude

    private var visible: [Landmark] {
        observatory.observatory.visibleLandmarks(filter: filter, order: order)
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.white.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 20) {
                        // 進捗率
                        progressSection
                        Button {
                            showReview.toggle()
                        } label: {
                            Label(showReview ? "科学クイズを閉じる" : "科学クイズを試す", systemImage: "questionmark.circle")
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.bordered)
                        .accessibilityIdentifier("observatory.quiz")
                        if showReview { ScienceReviewView() }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("図鑑の表示").font(.headline)
                            Picker("絞り込み", selection: $filter) {
                                ForEach(Observatory.CollectionFilter.allCases, id: \.self) { item in Text(item.rawValue).tag(item) }
                            }
                            .accessibilityIdentifier("observatory.filter")
                            Picker("並び順", selection: $order) {
                                ForEach(Observatory.CollectionOrder.allCases, id: \.self) { item in Text(item.rawValue).tag(item) }
                            }
                            Text("\(visible.count) 件表示").font(.caption)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        if visible.isEmpty {
                            Text("表示条件に合う地点はありません。").foregroundStyle(.secondary)
                        } else {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150))], spacing: 16) {
                                ForEach(visible) { landmark in
                                    LandmarkCard(landmark: landmark,
                                                 isDiscovered: observatory.isDiscovered(landmark.id),
                                                 firstReach: observatory.observatory.firstReachDates[landmark.id],
                                                 reachCount: observatory.observatory.totalReaches[landmark.id] ?? 0)
                                }
                            }
                        }
                        VStack(alignment: .leading, spacing: 10) {
                            Text("参考資料").font(.headline)
                            Text("月の平均距離・観測可能な宇宙の大きさ（2026年12月30日確認）")
                                .font(.caption).foregroundStyle(.secondary)
                            Link("NASA：月の基本情報", destination: URL(string: "https://science.nasa.gov/moon/facts/")!)
                            Link("NASA：観測可能な宇宙の大きさ", destination: URL(string: "https://www.nasa.gov/science-research/astrophysics/how-big-is-space-we-asked-a-nasa-expert-episode-61/")!)
                            Text("図鑑の数値は概数です。ゲーム内の高度とは区別しています。")
                                .font(.caption)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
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
    

}

// MARK: - Landmark Card

struct LandmarkCard: View {
    let landmark: Landmark
    let isDiscovered: Bool
    var firstReach: Date? = nil
    var reachCount: Int = 0
    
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
                Text(landmark.category.rawValue).font(.caption2)
                if landmark.altitude > JumpProgress.stageGoal {
                    Text("参考地点・範囲外").font(.caption2)
                } else {
                    if let firstReach {
                        Text("初発見 " + firstReach.formatted(date: .abbreviated, time: .omitted))
                            .font(.caption)
                    }
                    if reachCount > 0 { Text("到達：\(reachCount) 回").font(.caption) }
                }
            } else {
                Image(systemName: "questionmark")
                    .font(.system(size: 40))
                    .foregroundColor(.black.opacity(0.3))
                
                Text("到達条件： " + String(format: "%.0f m", landmark.altitude))
                    .font(.caption)
                    .foregroundColor(.black.opacity(0.7))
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

/// A repeatable, self-contained science check. No game records are affected.
struct ScienceReviewView: View {
    @State private var review = ScienceReview()

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("科学のミニクイズ").font(.title3.bold())
            Text("4問・記録には反映されません。")
                .font(.caption).foregroundStyle(.black.opacity(0.75))
            Text("回答済み：\(review.answeredCount) / \(ScienceQuestion.questions.count) 問")
                .font(.subheadline.weight(.medium))
                .accessibilityIdentifier("science.progress")
            ProgressView(value: review.progress)
                .tint(.black)
                .accessibilityLabel("回答済みの問題数")

            ForEach(Array(ScienceQuestion.questions.enumerated()), id: \.element.id) { index, question in
                VStack(alignment: .leading, spacing: 12) {
                    Text("Q\(index + 1). \(question.prompt)").font(.headline)
                    ForEach(question.choices.indices, id: \.self) { choice in
                        let state = review.choiceState(question: question, choice: choice)
                        Button {
                            review.answer(questionID: question.id, choice: choice)
                        } label: {
                            HStack {
                                Text(question.choices[choice])
                                Spacer()
                                if state == .correct {
                                    Label("正解", systemImage: "checkmark.circle.fill")
                                        .font(.caption.bold())
                                } else if state == .selectedIncorrect {
                                    Label("不正解", systemImage: "xmark.circle")
                                        .font(.caption.bold())
                                }
                            }
                            .frame(minHeight: 44)
                        }
                        .buttonStyle(ScienceChoiceStyle(state: state))
                        .accessibilityIdentifier("science.choice.\(question.id).\(choice)")
                        .disabled(review.answers[question.id] != nil)
                    }
                    if let selected = review.answers[question.id] {
                        Text(selected == question.correctIndex ? "正解！" : "正解は「" + question.choices[question.correctIndex] + "」です。")
                            .font(.headline)
                            .accessibilityIdentifier("science.feedback.\(question.id)")
                        Text(question.explanation).font(.body)
                    }
                }
            }
            if review.complete {
                Text("結果：\(review.score) / \(ScienceQuestion.questions.count) 問正解")
                    .font(.headline)
                Button("もう一度") { review = ScienceReview() }
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding()
        .background(Color.black.opacity(0.04), in: RoundedRectangle(cornerRadius: 12))
    }
}

/// Keep answers legible even after the button becomes disabled.
private struct ScienceChoiceStyle: ButtonStyle {
    let state: ScienceReview.ChoiceState
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(state == .correct ? Color.white : Color.black)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(state == .correct ? Color.black : Color.white)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(Color.black.opacity(state == .selectedIncorrect ? 1 : 0.3),
                                  lineWidth: state == .selectedIncorrect ? 2 : 1)
            )
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}
