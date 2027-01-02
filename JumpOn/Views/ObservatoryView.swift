import SwiftUI

/// 観測所（図鑑）画面
struct ObservatoryView: View {
    @ObservedObject var observatory: ObservatoryViewModel
    @Environment(\.dismiss) var dismiss
    @State private var showReview = false
    @State private var lastScienceAnswer: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var filter: Observatory.CollectionFilter = .all
    @State private var order: Observatory.CollectionOrder = .altitude

    private var visible: [Landmark] {
        observatory.observatory.visibleLandmarks(filter: filter, order: order)
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color.white.ignoresSafeArea()

                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 20) {
                            // 進捗率
                            progressSection
                            Button {
                                showReview.toggle()
                                lastScienceAnswer = nil
                            } label: {
                                Label(showReview ? "科学クイズを閉じる" : "科学クイズを試す", systemImage: "questionmark.circle")
                                    .frame(maxWidth: .infinity, minHeight: 44)
                            }
                            .buttonStyle(.bordered)
                            .accessibilityIdentifier("observatory.quiz")
                            if showReview {
                                ScienceReviewView { lastScienceAnswer = $0 }
                                    .id("science-start")
                            }

                            VStack(alignment: .leading, spacing: 8) {
                                Text("図鑑の表示").font(.headline)
                                Text("絞り込み").font(.subheadline.weight(.medium))
                                Menu {
                                    ForEach(Observatory.CollectionFilter.allCases, id: \.self) { item in
                                        Button {
                                            filter = item
                                        } label: {
                                            if filter == item { Label(item.rawValue, systemImage: "checkmark") }
                                            else { Text(item.rawValue) }
                                        }
                                    }
                                } label: {
                                    HStack {
                                        Text(filter.rawValue)
                                        Spacer()
                                        Image(systemName: "chevron.up.chevron.down")
                                    }
                                    .frame(minHeight: 44)
                                }
                                .buttonStyle(.bordered)
                                .accessibilityLabel("絞り込み")
                                .accessibilityValue(filter.rawValue)
                                .accessibilityIdentifier("observatory.filter")
                                Text("並び順").font(.subheadline.weight(.medium))
                                Menu {
                                    ForEach(Observatory.CollectionOrder.allCases, id: \.self) { item in
                                        Button {
                                            order = item
                                        } label: {
                                            if order == item { Label(item.rawValue, systemImage: "checkmark") }
                                            else { Text(item.rawValue) }
                                        }
                                    }
                                } label: {
                                    HStack {
                                        Text(order.rawValue)
                                        Spacer()
                                        Image(systemName: "chevron.up.chevron.down")
                                    }
                                    .frame(minHeight: 44)
                                }
                                .buttonStyle(.bordered)
                                .accessibilityLabel("並び順")
                                .accessibilityValue(order.rawValue)
                                .accessibilityIdentifier("observatory.order")
                                Text("\(visible.count) 件表示")
                                    .font(.caption)
                                    .accessibilityIdentifier("observatory.visibleCount")
                                if filter == .reference {
                                    Text("参考地点は10 kmの範囲外で、図鑑完成度や発見回数には含まれません。")
                                        .font(.caption)
                                        .accessibilityIdentifier("observatory.referenceNote")
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .id("collection-start")
                            if visible.isEmpty {
                                Text("表示条件に合う地点はありません。").foregroundStyle(.secondary)
                                Button("すべて表示") { filter = .all }
                                    .buttonStyle(.bordered)
                                    .frame(minHeight: 44)
                            } else {
                                LazyVGrid(columns: [GridItem(dynamicTypeSize.isAccessibilitySize ? .flexible() : .adaptive(minimum: 150))], spacing: 16) {
                                    ForEach(visible) { landmark in
                                        LandmarkCard(landmark: landmark,
                                                     isDiscovered: landmark.altitude <= JumpProgress.stageGoal && observatory.isDiscovered(landmark.id),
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
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        if showReview {
                            VStack(spacing: 0) {
                                Divider()
                                Group {
                                    if dynamicTypeSize.isAccessibilitySize {
                                        VStack(spacing: 6) { reviewNavigation(proxy: proxy) }
                                    } else {
                                        HStack(spacing: 12) { reviewNavigation(proxy: proxy) }
                                    }
                                }
                                .padding(.horizontal)
                                .padding(.vertical, 8)
                            }
                            .background(.background)
                        }
                    }
                    .onChange(of: lastScienceAnswer) { _, id in
                        guard showReview else { return }
                        let anchor = id.map { "science-feedback-\($0)" } ?? "science-start"
                        if reduceMotion { proxy.scrollTo(anchor, anchor: .top) }
                        else { withAnimation { proxy.scrollTo(anchor, anchor: .top) } }
                    }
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

    /// Keep these visible while the quiz is open, without relying on toolbar menu hit testing.
    @ViewBuilder
    private func reviewNavigation(proxy: ScrollViewProxy) -> some View {
        Button {
            if reduceMotion { proxy.scrollTo("collection-start", anchor: .top) }
            else { withAnimation { proxy.scrollTo("collection-start", anchor: .top) } }
        } label: {
            Text("図鑑へ")
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.bordered)
        .accessibilityIdentifier("observatory.goCollection")
        Button {
            if reduceMotion { proxy.scrollTo("science-start", anchor: .top) }
            else { withAnimation { proxy.scrollTo("science-start", anchor: .top) } }
        } label: {
            Text("クイズへ戻る")
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.bordered)
        .accessibilityIdentifier("observatory.goQuiz")
    }

    // MARK: - Progress Section

    private var progressSection: some View {
        VStack(spacing: 12) {
            Text("このステージの図鑑完成度")
                .font(.subheadline)
                .foregroundColor(.black.opacity(0.6))

            Text(observatory.completionPercentage)
                .font(.largeTitle.monospacedDigit())
                .foregroundColor(.black)

            Text("\(observatory.discoveredCount) / \(Landmark.playableLandmarks.count) 発見")
                .font(.subheadline)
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
                    .font(.subheadline)
                    .foregroundColor(.black)
                    .multilineTextAlignment(.center)

                Text(landmark.quantityLabel + " 約 " + landmark.displayQuantity)
                    .font(.caption.monospacedDigit())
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


}

#Preview {
    ObservatoryView(observatory: ObservatoryViewModel())
}

/// A repeatable, self-contained science check. No game records are affected.
struct ScienceReviewView: View {
    @State private var review = ScienceReview()
    var onAnswer: (String?) -> Void = { _ in }
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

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
                            if review.answer(questionID: question.id, choice: choice) { onAnswer(question.id) }
                        } label: {
                            let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
                            layout {
                                Text(question.choices[choice])
                                    .frame(maxWidth: .infinity, alignment: .leading)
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
                        VStack(alignment: .leading, spacing: 8) {
                            Text(selected == question.correctIndex ? "正解！" : "正解は「" + question.choices[question.correctIndex] + "」です。")
                                .font(.headline)
                                .accessibilityIdentifier("science.feedback.\(question.id)")
                            if selected != question.correctIndex {
                                Text("あなたの回答：" + question.choices[selected])
                                    .font(.subheadline)
                                    .accessibilityIdentifier("science.selected.\(question.id)")
                            }
                            Text(question.explanation).font(.body)
                                .accessibilityIdentifier("science.explanation.\(question.id)")
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .id("science-feedback-\(question.id)")
                    }
                }
            }
            if review.complete {
                VStack(alignment: .leading, spacing: 10) {
                    Text("結果：\(review.score) / \(ScienceQuestion.questions.count) 問正解")
                        .font(.headline)
                        .accessibilityIdentifier("science.summary")
                    Text(review.score == ScienceQuestion.questions.count
                         ? "全問正解です。図鑑でも確かめてみましょう。"
                         : "間違えた問題の説明を読み返し、もう一度試してみましょう。")
                        .font(.body)
                }
                Button("もう一度") {
                    review = ScienceReview()
                    onAnswer(nil)
                }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("science.retry")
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
