import SwiftUI

/// 白い虚無のマップ - メインホーム画面
struct SkyMapView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    var bestHeight: Double = 0
    var streakDays: Int = 0
    private var progress: JumpProgress { JumpProgress(bestHeight: bestHeight) }
    private var nodes: [MapNode] { MapNode.nodes(bestHeight: progress.bestHeight) }
    private var currentNodeIndex: Int { nodes.lastIndex(where: { $0.isReached }) ?? 0 }

    // ゲーム開始コールバック
    var onStartGame: () -> Void = {}
    var onHelp: () -> Void = {}
    var onObservatory: () -> Void = {}
    var onHistory: () -> Void = {}
    
    var body: some View {
        ZStack {
            // 純白背景
            Color.white
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                if dynamicTypeSize.isAccessibilitySize {
                    // Avoid compressing the map and navigation into a fixed-height stack.
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            statusBar
                            goalSummary
                            navigationButtons
                            Text("到達点マップ")
                                .font(.headline)
                                .padding(.horizontal, 24)
                                .accessibilityIdentifier("home.accessibleMap")
                            mapContent
                        }
                        .padding(.vertical, 12)
                    }
                } else {
                    statusBar
                    goalSummary
                    ScrollViewReader { proxy in
                        ScrollView(.vertical, showsIndicators: false) {
                            mapContent.padding(.vertical, 28)
                        }
                        .onAppear {
                            if reduceMotion {
                                proxy.scrollTo(nodes[currentNodeIndex].id, anchor: .center)
                            } else {
                                withAnimation { proxy.scrollTo(nodes[currentNodeIndex].id, anchor: .center) }
                            }
                        }
                    }
                    navigationButtons
                }
                jumpButton
            }
        }
    }

    private var goalSummary: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("ステージ目標 10 km").font(.caption.weight(.semibold))
            ProgressView(value: progress.goalFraction).tint(.black)
                .accessibilityLabel("ステージ目標への進捗")
            if let next = MapNode.nextMilestone(after: progress.bestHeight),
               let remaining = next.remainingMeters(after: progress.bestHeight) {
                Text("次の到達点：\(next.name)まで \(remaining) m")
                    .font(.subheadline.weight(.medium))
            } else {
                Text("全到達点を達成！").font(.subheadline.bold())
            }
            Text(progress.goalFraction >= 1 ? "10 kmの目標達成！" : "10 kmまで " + String(format: "%.0f m", (JumpProgress.stageGoal - progress.bestHeight).rounded(.up)))
                .font(.caption).foregroundStyle(.black.opacity(0.7))
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 10)
    }

    private var navigationButtons: some View {
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
        return layout {
            Button(action: onHelp) { Text("遊び方").frame(minHeight: 44) }
                .accessibilityIdentifier("home.help")
            Button(action: onObservatory) { Text("観測所").frame(minHeight: 44) }
                .accessibilityIdentifier("home.observatory")
            Button(action: onHistory) { Text("記録").frame(minHeight: 44) }
                .accessibilityIdentifier("home.history")
        }
        .buttonStyle(.bordered)
        .tint(.black)
        .controlSize(.large)
        .frame(maxWidth: .infinity)
        .padding(.bottom, 8)
    }

    private var statusBar: some View {
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10)) : AnyLayout(HStackLayout())
        return layout {
            VStack(alignment: .leading, spacing: 2) {
                Text("最高高度").font(.caption)
                Text(JumpProgress.heightLabel(progress.bestHeight)).font(.subheadline.monospacedDigit().weight(.medium))
                    .accessibilityIdentifier("home.best")
            }
            .accessibilityElement(children: .combine)
            if !dynamicTypeSize.isAccessibilitySize { Spacer() }
            VStack(alignment: .leading, spacing: 2) {
                Text("連続記録").font(.caption)
                Text("\(streakDays)日").font(.subheadline.monospacedDigit().weight(.medium))
            }
            .accessibilityElement(children: .combine)
        }
        .foregroundColor(.black)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    // MARK: - マップコンテンツ
    private var mapContent: some View {
        VStack(spacing: 0) {
            // ノードを逆順（上から下 = 月→地面）で表示
            ForEach(Array(nodes.enumerated().reversed()), id: \.element.id) { index, node in
                VStack(spacing: 0) {
                    // ノード（棒人間はオーバーレイで別途描画）
                    MapNodeView(
                        node: node,
                        isCurrentPosition: index == currentNodeIndex
                    )
                    .id(node.id)
                    .accessibilityElement(children: .combine)
                    .accessibilityValue(Double(node.altitude) > JumpProgress.stageGoal ? "参考地点・現在のステージ範囲外" : (node.isReached ? "到達済み" : "未到達"))
                    .padding(.horizontal, 20)
                    
                    // 最後のノード以外は点線を表示
                    if index > 0 {
                        DottedLineView(height: 38)
                            .padding(.vertical, 10)
                    }
                }
            }
        }
    }
    
    // MARK: - 「飛ぶ」ボタン
    private var jumpButton: some View {
        Button(action: onStartGame) {
            Text("すぐ遊ぶ")
                .font(.title2.weight(.medium))
                .foregroundColor(.black)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 60)
                .overlay(
                    RoundedRectangle(cornerRadius: 0)
                        .stroke(Color.black, lineWidth: 1)
                )
        }
        .accessibilityIdentifier("home.start")
        .padding(.horizontal, 40)
        .padding(.bottom, 20)
    }
    

}

#Preview {
    SkyMapView()
}

// Repeatable, non-scoring examples. The real game uses this same grade function.
struct JumpHelpView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("jumpon_timing_haptics_v1") private var hapticsEnabled = true
    @State private var practiceStart: Date?
    @State private var pace: TimingPracticePace = .normal
    @State private var practiceResult: TapTiming?
    @State private var fill = 10.0
    @State private var selected: TapTiming?
    @State private var examples = TimingExampleProgress()
    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("10 kmを目指そう").font(.title2.bold())
                    Text("ゲージを見てジャンプを押します。着地・目標達成・タイミングミスで1回のプレイが終わります。")
                    Text("判定の見本").font(.headline)
                    Text("スライダーまたは見本のボタンでゲージを動かし、3種類の判定を試せます。この練習は記録に残りません。")
                    ViewThatFits(in: .horizontal) {
                        HStack { exampleButtons }
                        VStack(alignment: .leading) { exampleButtons }
                    }
                    Text("試した判定：\(examples.tried.count) / 3")
                        .font(.subheadline.monospacedDigit())
                        .accessibilityIdentifier("practice.examplesCount")
                    Slider(value: $fill, in: 0...100, step: 1)
                        .accessibilityLabel("練習ゲージ")
                        .accessibilityValue("\(Int(fill))%")
                        .onChange(of: fill) { _, _ in selected = nil }
                    TimingGaugeView(fill: fill)
                    Text(TapTiming.grade(fill: fill).rawValue + " · " + TapTiming.grade(fill: fill).hint)
                    Button("判定を試す") { selected = examples.tryExample(fill: fill) }
                        .accessibilityIdentifier("practice.exampleTry")
                        .buttonStyle(.borderedProminent)
                    if let selected {
                        Text("判定: " + selected.rawValue).font(.headline)
                        Text(selected.resultHint).font(.body)
                    }
                    if examples.complete {
                        Label("3種類の判定を確認しました", systemImage: "checkmark.circle")
                            .font(.subheadline.bold())
                            .accessibilityIdentifier("practice.examplesComplete")
                    }
                    Divider()
                    Text("タイミング練習").font(.headline)
                    Text("動くゲージで判定を試せます。記録や図鑑は更新されません。")
                    Picker("練習の速度", selection: $pace) {
                        ForEach(TimingPracticePace.allCases, id: \.self) { option in
                            Text(option.rawValue).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("practice.pace")
                    .disabled(practiceStart != nil)
                    Text("ゆっくり設定は練習専用です。通常プレイの判定や記録は変わりません。")
                        .font(.caption)
                    if let start = practiceStart {
                        TimelineView(.animation(minimumInterval: 1.0 / 60)) { context in
                            let value = pace.fill(elapsed: max(0, context.date.timeIntervalSince(start)))
                            let grade = TapTiming.grade(fill: value)
                            TimingGaugeView(fill: value)
                            Text(grade.rawValue + " · " + grade.hint)
                            Button("タップ") {
                                practiceResult = grade
                                practiceStart = nil
                            }
                            .buttonStyle(.borderedProminent)
                            .accessibilityIdentifier("practice.tap")
                        }
                        Button("練習を中断") { practiceStart = nil }
                    } else {
                        if let practiceResult {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("練習判定: " + practiceResult.rawValue).font(.headline)
                                    .accessibilityIdentifier("practice.result")
                                Text(practiceResult.resultHint)
                            }
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.black.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
                            .id("practice-feedback")
                        }
                        Button("練習を始める") {
                            practiceResult = nil
                            practiceStart = Date()
                        }
                        .buttonStyle(.borderedProminent)
                        .accessibilityIdentifier("practice.start")
                    }
                    Divider()
                    VStack(alignment: .leading, spacing: 12) {
                        Text("振動の設定").font(.headline)
                        Toggle("ゲーム判定の振動", isOn: $hapticsEnabled)
                            .frame(minHeight: 44)
                            .accessibilityIdentifier("settings.haptics")
                        Text(hapticsEnabled ? "通常プレイの判定を振動でもお知らせします。" : "通常プレイの判定は画面表示だけでお知らせします。")
                            .accessibilityIdentifier("settings.hapticsDescription")
                        Text("この設定を変えてもプレイ記録や判定は変わりません。端末に保存されます。")
                            .font(.caption)
                    }
                    .id("help-settings")
                    Text("実際の運動を再現するシミュレーションではなく、タイミングで遊ぶゲームです。")
                        .foregroundStyle(.secondary)
                }
                .padding()
            }
            .onChange(of: practiceResult) { _, grade in
                guard grade != nil else { return }
                if reduceMotion { proxy.scrollTo("practice-feedback", anchor: .center) }
                else { withAnimation { proxy.scrollTo("practice-feedback", anchor: .center) } }
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        if reduceMotion { proxy.scrollTo("help-settings", anchor: .bottom) }
                        else { withAnimation { proxy.scrollTo("help-settings", anchor: .bottom) } }
                    } label: {
                        Label("振動設定", systemImage: "gearshape")
                    }
                    .accessibilityIdentifier("settings.jump")
                }
            }
            }
            .onChange(of: scenePhase) { _, phase in
                if phase != .active { practiceStart = nil }
            }
            .navigationTitle("遊び方")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("閉じる") { dismiss() }
                }
            }
        }
    }

    @ViewBuilder
    private var exampleButtons: some View {
        ForEach(TimingExampleProgress.sampleFills, id: \.self) { value in
            let grade = TapTiming.grade(fill: value)
            Button {
                fill = value
                selected = nil
            } label: {
                Label(grade.rawValue, systemImage: examples.tried.contains(grade) ? "checkmark.circle.fill" : "circle")
                    .frame(minHeight: 44)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("practice.example.\(grade.rawValue)")
            .accessibilityValue(examples.tried.contains(grade) ? "確認済み" : "未確認")
        }
    }
}

struct JumpHistoryView: View {
    @Environment(\.dismiss) private var dismiss
    let history: JumpHistory
    var onClear: () -> Void = {}
    @State private var confirmClear = false
    @State private var filter: JumpHistory.Filter = .all
    @State private var showRecentDays = false
    @State private var showTimingBreakdown = false

    var body: some View {
        NavigationStack {
            List {
                Section("保存中の記録（直近50回まで）") {
                    Text("今日の記録：\(history.count(on: Date())) 回")
                        .accessibilityIdentifier("history.todayCount")
                    if let height = history.bestSavedHeight {
                        Text("保存分の最高高度：\(JumpProgress.heightLabel(height))")
                    }
                    Text("目標達成：\(history.targetCount) / \(history.entries.count) 回")
                    Text("PERFECT：\(history.perfectCount) / \(history.recordedTimingCount) 判定記録")
                    Text("判定を記録せず終了した回や、判定情報のない古い履歴は、判定数に含めていません。")
                        .font(.caption).foregroundStyle(.secondary)
                    Button {
                        showTimingBreakdown.toggle()
                    } label: {
                        Label(showTimingBreakdown ? "判定の内訳を閉じる" : "判定の内訳を見る",
                              systemImage: showTimingBreakdown ? "chevron.up" : "chevron.down")
                            .frame(minHeight: 44)
                    }
                    .accessibilityIdentifier("history.timingBreakdown")
                    if showTimingBreakdown {
                        let breakdown = history.timingBreakdown
                        Text("PERFECT：\(breakdown.perfect) 回")
                            .accessibilityIdentifier("history.timing.perfect")
                        Text("GOOD：\(breakdown.good) 回")
                            .accessibilityIdentifier("history.timing.good")
                        Text("MISS：\(breakdown.miss) 回")
                            .accessibilityIdentifier("history.timing.miss")
                        Text("判定情報なし：\(breakdown.unrecorded) 回")
                            .accessibilityIdentifier("history.timing.unrecorded")
                        Text("合計：\(breakdown.total) 回")
                            .accessibilityIdentifier("history.timing.total")
                        Text("1回のプレイにつき、保存された判定を1件として数えています。練習や全期間の判定数ではありません。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Section {
                    Button {
                        showRecentDays.toggle()
                    } label: {
                        Label(showRecentDays ? "日別記録を閉じる" : "直近7日の日別記録",
                              systemImage: showRecentDays ? "chevron.up" : "chevron.down")
                            .frame(minHeight: 44)
                    }
                    .accessibilityIdentifier("history.recentDays")
                    if showRecentDays {
                        Text("今日を含む7日間の保存中の記録だけを集計します。50件の上限や履歴消去により、過去の回数が欠けることがあります。")
                            .font(.caption)
                        ForEach(Array(history.recentDays(through: Date()).enumerated()), id: \.element.id) { index, day in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(index == 0 ? "今日" : day.date.formatted(date: .abbreviated, time: .omitted))
                                    .font(.headline)
                                Text("保存分：\(day.count) 回・目標達成：\(day.targetCount) 回")
                                    .accessibilityIdentifier("history.dayCount.\(index)")
                                if let best = day.bestHeight {
                                    Text("最高高度：" + JumpProgress.heightLabel(best))
                                } else {
                                    Text("保存中の記録なし").font(.caption)
                                }
                            }
                        }
                    }
                }
                Section("履歴") {
                    Menu {
                        ForEach(JumpHistory.Filter.allCases, id: \.self) { option in
                            Button {
                                filter = option
                            } label: {
                                if filter == option {
                                    Label(option.rawValue, systemImage: "checkmark")
                                } else {
                                    Text(option.rawValue)
                                }
                            }
                        }
                    } label: {
                        ViewThatFits(in: .horizontal) {
                            HStack {
                                Text("絞り込み")
                                Spacer()
                                Label(filter.rawValue, systemImage: "chevron.up.chevron.down")
                            }
                            VStack(alignment: .leading) {
                                Text("絞り込み")
                                Label(filter.rawValue, systemImage: "chevron.up.chevron.down")
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .frame(minHeight: 44)
                    }
                    .accessibilityLabel("履歴の絞り込み")
                    .accessibilityValue(filter.rawValue)
                    .accessibilityIdentifier("history.filter")
                    let visible = history.matching(filter)
                    Text("\(visible.count) / \(history.entries.count) 件表示")
                        .font(.subheadline)
                        .accessibilityIdentifier("history.visibleCount")
                    if visible.isEmpty {
                        Text(history.entries.isEmpty ? "まだプレイ記録はありません。" : "条件に合う記録はありません。")
                            .foregroundStyle(.secondary)
                        if !history.entries.isEmpty {
                            Button("すべての記録を表示") { filter = .all }
                                .frame(minHeight: 44)
                        }
                    }
                    ForEach(visible) { entry in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(JumpProgress.heightLabel(entry.result.maxHeight)).font(.headline)
                            Text(entry.result.outcome.label)
                            Text("判定: " + (entry.result.timing?.rawValue ?? "情報なし"))
                            Text(entry.date.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
            .navigationTitle("プレイ記録")
            .alert("プレイ履歴を消去しますか？", isPresented: $confirmClear) {
                Button("キャンセル", role: .cancel) {}
                Button("履歴を消去", role: .destructive) { onClear(); filter = .all }
            } message: {
                Text("端末の直近50回までの記録だけを消去します。自己ベスト、連続記録、図鑑の発見は残ります。元に戻せません。")
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("消去", role: .destructive) { confirmClear = true }
                        .disabled(history.entries.isEmpty)
                        .accessibilityIdentifier("history.clear")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("閉じる") { dismiss() }
                }
            }
        }
    }
}

/// Shared display only: threshold ticks use the same constants as the game's grade.
struct TimingGaugeView: View {
    let fill: Double
    private var bounded: Double { fill.isFinite ? min(max(fill, 0), 100) : 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.black.opacity(0.14))
                    Capsule().fill(.black).frame(width: geometry.size.width * bounded / 100)
                    ForEach([TapTiming.goodThreshold, TapTiming.perfectThreshold], id: \.self) { threshold in
                        Rectangle().fill(.white)
                            .frame(width: 3, height: 12)
                            .overlay(Rectangle().strokeBorder(.black, lineWidth: 1))
                            .offset(x: geometry.size.width * threshold / 100 - 1.5)
                    }
                }
            }
            .frame(height: 12)
            Text("PERFECT：80%を超えた位置")
                .font(.caption2)
                .foregroundStyle(.black.opacity(0.75))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("タイミング")
        .accessibilityValue("\(Int(bounded.rounded(.down))) パーセント、" + TapTiming.grade(fill: bounded).rawValue)
        .accessibilityHint("パーフェクトは80パーセントを超えた位置")
    }
}
