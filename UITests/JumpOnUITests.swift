import XCTest

final class JumpOnUITests: XCTestCase {
    @MainActor
    func testPauseFinishRetryAndHistory() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        let start = app.buttons["home.start"]
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        let historyButton = app.buttons["home.history"]
        historyButton.tap()
        let todayCount = app.staticTexts["history.todayCount"]
        XCTAssertTrue(todayCount.waitForExistence(timeout: 10))
        func count() -> Int {
            Int(todayCount.label.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()) ?? -1
        }
        let initial = count()
        XCTAssertGreaterThanOrEqual(initial, 0)
        app.buttons["閉じる"].tap()
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        start.tap()
        let pause = app.buttons["play.pause"]
        let jump = app.buttons["play.jump"]
        XCTAssertTrue(pause.waitForExistence(timeout: 10))
        XCTAssertTrue(jump.waitForExistence(timeout: 5))
        pause.tap()
        XCTAssertFalse(jump.isEnabled)
        pause.tap()
        XCTAssertTrue(jump.isEnabled)
        // A background/foreground round trip must not silently restart the gauge.
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(pause.waitForExistence(timeout: 10))
        XCTAssertEqual(pause.label, "再開")
        XCTAssertFalse(jump.isEnabled)
        pause.tap()
        XCTAssertTrue(jump.isEnabled)
        let play = XCTAttachment(screenshot: app.screenshot())
        play.name = "play-screen"
        play.lifetime = .keepAlways
        add(play)
        app.buttons["play.finish"].tap()
        XCTAssertTrue(app.staticTexts["result.outcome"].waitForExistence(timeout: 10))
        let resultScreenshot = XCTAttachment(screenshot: app.screenshot())
        resultScreenshot.name = "result-screen"
        resultScreenshot.lifetime = .keepAlways
        add(resultScreenshot)
        XCTAssertTrue(app.buttons["result.share"].isHittable)
        XCTAssertTrue(app.buttons["result.map"].isHittable)
        XCTAssertTrue(app.buttons["result.retry"].isHittable)
        XCTAssertEqual(app.staticTexts["result.height"].label, "0 m")
        XCTAssertEqual(app.staticTexts["result.progressPercent"].label, "0%")
        XCTAssertTrue(app.staticTexts["result.noTimingHint"].exists)
        app.buttons["result.retry"].tap()
        XCTAssertTrue(jump.waitForExistence(timeout: 10))
        // Exercise the real jump button; timing is not fixed, so any outcome is acceptable.
        jump.tap()
        let outcome = app.staticTexts["result.outcome"]
        if !outcome.waitForExistence(timeout: 3) {
            let finish = app.buttons["play.finish"]
            if finish.exists && finish.isHittable { finish.tap() }
        }
        XCTAssertTrue(outcome.waitForExistence(timeout: 10))
        app.buttons["result.map"].tap()
        let history = app.buttons["home.history"]
        XCTAssertTrue(history.waitForExistence(timeout: 10))
        history.tap()
        XCTAssertTrue(app.navigationBars["プレイ記録"].waitForExistence(timeout: 10))
        XCTAssertTrue(todayCount.waitForExistence(timeout: 10))
        // History is capped at 50 entries. Two ended runs contribute at most two more.
        XCTAssertEqual(count(), min(50, initial + 2))
        let expectedDailyCount = count()
        let breakdownButton = app.buttons["history.timingBreakdown"]
        for _ in 0..<3 where !breakdownButton.isHittable { app.swipeUp() }
        XCTAssertTrue(breakdownButton.isHittable)
        breakdownButton.tap()
        func breakdownCount(_ key: String) -> Int {
            let label = app.staticTexts["history.timing." + key]
            for _ in 0..<3 where !label.isHittable { app.swipeUp() }
            XCTAssertTrue(label.waitForExistence(timeout: 5))
            let number = Int(label.label.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()) ?? -1
            XCTAssertGreaterThanOrEqual(number, 0)
            return number
        }
        let perfectCount = breakdownCount("perfect")
        let goodCount = breakdownCount("good")
        let missCount = breakdownCount("miss")
        let unknownCount = breakdownCount("unrecorded")
        let totalCount = breakdownCount("total")
        XCTAssertEqual(perfectCount + goodCount + missCount + unknownCount, totalCount)
        XCTAssertGreaterThanOrEqual(unknownCount, 1)
        let breakdownScreenshot = XCTAttachment(screenshot: app.screenshot())
        breakdownScreenshot.name = "history-timing-breakdown"
        breakdownScreenshot.lifetime = .keepAlways
        add(breakdownScreenshot)
        for _ in 0..<3 where !breakdownButton.isHittable { app.swipeDown() }
        XCTAssertTrue(breakdownButton.isHittable)
        breakdownButton.tap()
        let days = app.buttons["history.recentDays"]
        XCTAssertTrue(days.waitForExistence(timeout: 10))
        if !days.isHittable { app.swipeUp() }
        days.tap()
        let dailyCount = app.staticTexts["history.dayCount.0"]
        if !dailyCount.isHittable { app.swipeUp() }
        XCTAssertTrue(dailyCount.waitForExistence(timeout: 10))
        XCTAssertTrue(dailyCount.label.hasPrefix("保存分：\(expectedDailyCount) 回"))
        let dailyScreenshot = XCTAttachment(screenshot: app.screenshot())
        dailyScreenshot.name = "history-by-day"
        dailyScreenshot.lifetime = .keepAlways
        add(dailyScreenshot)
        if !days.isHittable { app.swipeDown() }
        XCTAssertTrue(days.isHittable)
        days.tap()
        app.buttons["history.clear"].tap()
        XCTAssertTrue(app.alerts["プレイ履歴を消去しますか？"].waitForExistence(timeout: 5))
        app.alerts.buttons["キャンセル"].tap()
        XCTAssertEqual(count(), min(50, initial + 2))
        let filter = app.buttons["history.filter"]
        for _ in 0..<3 where !filter.isHittable { app.swipeUp() }
        XCTAssertTrue(filter.isHittable)
        let visibleCount = app.staticTexts["history.visibleCount"]
        XCTAssertTrue(visibleCount.waitForExistence(timeout: 5))
        let allCountLabel = visibleCount.label
        filter.tap()
        let unknown = app.buttons["判定情報なし"]
        XCTAssertTrue(unknown.waitForExistence(timeout: 5))
        unknown.tap()
        let parts = visibleCount.label.split(separator: "/")
        XCTAssertEqual(parts.count, 2)
        let filteredCount = Int(parts[0].trimmingCharacters(in: .whitespaces)) ?? 0
        XCTAssertGreaterThanOrEqual(filteredCount, 1)
        XCTAssertEqual(filteredCount, unknownCount)
        XCTAssertEqual(Int(parts[1].components(separatedBy: CharacterSet.decimalDigits.inverted).joined()), totalCount)
        XCTAssertTrue(allCountLabel.hasSuffix(String(parts[1])))
        let filterScreenshot = XCTAttachment(screenshot: app.screenshot())
        filterScreenshot.name = "history-unrecorded-filter"
        filterScreenshot.lifetime = .keepAlways
        add(filterScreenshot)
        filter.tap()
        app.buttons["すべて"].tap()
        XCTAssertEqual(visibleCount.label, allCountLabel)
        for _ in 0..<3 where !todayCount.isHittable { app.swipeDown() }
        XCTAssertTrue(todayCount.isHittable)
        XCTAssertEqual(count(), expectedDailyCount)
        let historyScreenshot = XCTAttachment(screenshot: app.screenshot())
        historyScreenshot.name = "history-screen"
        historyScreenshot.lifetime = .keepAlways
        add(historyScreenshot)
        // Persist only the completed records; no guessed values or additional run.
        let savedCount = count()
        app.terminate()
        app.launch()
        XCTAssertTrue(history.waitForExistence(timeout: 10))
        history.tap()
        XCTAssertTrue(todayCount.waitForExistence(timeout: 10))
        XCTAssertEqual(count(), savedCount)
        // This is the isolated Simulator test app, never a user's device.
        app.buttons["history.clear"].tap()
        XCTAssertTrue(app.alerts["プレイ履歴を消去しますか？"].waitForExistence(timeout: 5))
        app.alerts.buttons["履歴を消去"].tap()
        XCTAssertEqual(count(), 0)
        XCTAssertFalse(app.buttons["history.clear"].isEnabled)
        app.terminate()
        app.launch()
        XCTAssertTrue(history.waitForExistence(timeout: 10))
        history.tap()
        XCTAssertTrue(todayCount.waitForExistence(timeout: 10))
        XCTAssertEqual(count(), 0)
    }

    @MainActor
    func testScienceReviewIsOptionalAndShowsFeedback() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        let history = app.buttons["home.history"]
        XCTAssertTrue(history.waitForExistence(timeout: 10))
        history.tap()
        let count = app.staticTexts["history.todayCount"]
        XCTAssertTrue(count.waitForExistence(timeout: 10))
        let before = count.label
        app.buttons["閉じる"].tap()
        let observatory = app.buttons["home.observatory"]
        XCTAssertTrue(observatory.waitForExistence(timeout: 10))
        observatory.tap()
        let quiz = app.buttons["observatory.quiz"]
        XCTAssertTrue(quiz.waitForExistence(timeout: 10))
        quiz.tap()
        let answer = app.buttons["science.choice.units.2"]
        for _ in 0..<3 where !answer.isHittable { app.swipeUp() }
        XCTAssertTrue(answer.waitForExistence(timeout: 10))
        XCTAssertTrue(answer.isHittable)
        answer.tap()
        let feedback = app.staticTexts["science.feedback.units"]
        XCTAssertTrue(feedback.waitForExistence(timeout: 5))
        XCTAssertEqual(feedback.label, "正解！")
        XCTAssertFalse(answer.isEnabled)
        let progress = app.staticTexts["science.progress"]
        XCTAssertEqual(progress.label, "回答済み：1 / 4 問")
        let explanation = app.staticTexts["science.explanation.units"]
        XCTAssertTrue(explanation.waitForExistence(timeout: 5))
        let frame = app.windows.firstMatch.frame
        let fullyVisible = NSPredicate { _, _ in frame.contains(explanation.frame) && explanation.isHittable }
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: fullyVisible, object: explanation)], timeout: 5), .completed)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "science-review"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        // Read the collection without closing or losing the in-progress optional quiz.
        let goCollection = app.buttons["science.goCollection.units"]
        let goQuiz = app.buttons["observatory.goQuiz"]
        XCTAssertTrue(goCollection.waitForExistence(timeout: 5))
        for _ in 0..<3 where !goCollection.isHittable { app.swipeUp() }
        XCTAssertTrue(goCollection.isHittable)
        goCollection.tap()
        let collectionFilter = app.buttons["observatory.filter"]
        let collectionVisible = NSPredicate { _, _ in collectionFilter.isHittable && goQuiz.isHittable }
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: collectionVisible, object: collectionFilter)], timeout: 10), .completed)
        let collectionScreenshot = XCTAttachment(screenshot: app.screenshot())
        collectionScreenshot.name = "observatory-collection-during-quiz"
        collectionScreenshot.lifetime = .keepAlways
        add(collectionScreenshot)
        XCTAssertTrue(goQuiz.isHittable)
        goQuiz.tap()
        let resumedProgress = NSPredicate { _, _ in progress.isHittable && progress.label == "回答済み：1 / 4 問" }
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: resumedProgress, object: progress)], timeout: 10), .completed)
        XCTAssertFalse(answer.isEnabled)
        let resumedScreenshot = XCTAttachment(screenshot: app.screenshot())
        resumedScreenshot.name = "observatory-quiz-resumed"
        resumedScreenshot.lifetime = .keepAlways
        add(resumedScreenshot)
        // Complete the optional quiz, including a misconception, then restart it.
        for (id, choice) in [("lightyear", 1), ("moon", 1), ("comparison", 1)] {
            let button = app.buttons["science.choice.\(id).\(choice)"]
            for _ in 0..<3 where !button.isHittable { app.swipeUp() }
            XCTAssertTrue(button.isHittable)
            button.tap()
            let feedback = app.staticTexts["science.feedback.\(id)"]
            XCTAssertTrue(feedback.waitForExistence(timeout: 10))
            if id == "lightyear" {
                XCTAssertEqual(feedback.label, "正解は「距離」です。")
                XCTAssertEqual(app.staticTexts["science.selected.lightyear"].label, "あなたの回答：時間")
            }
        }
        let summary = app.staticTexts["science.summary"]
        for _ in 0..<3 where !summary.isHittable { app.swipeUp() }
        XCTAssertTrue(summary.waitForExistence(timeout: 10))
        XCTAssertEqual(summary.label, "結果：3 / 4 問正解")
        let completed = XCTAttachment(screenshot: app.screenshot())
        completed.name = "science-completed"
        completed.lifetime = .keepAlways
        add(completed)
        let retry = app.buttons["science.retry"]
        if !retry.isHittable { app.swipeUp() }
        XCTAssertTrue(retry.isHittable)
        retry.tap()
        let progressVisible = NSPredicate { _, _ in progress.isHittable && progress.label == "回答済み：0 / 4 問" }
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: progressVisible, object: progress)], timeout: 10), .completed)
        XCTAssertTrue(answer.isEnabled)
        XCTAssertFalse(summary.exists)

        app.buttons["閉じる"].tap()
        XCTAssertTrue(app.buttons["home.start"].waitForExistence(timeout: 10))
        XCTAssertTrue(history.waitForExistence(timeout: 10))
        history.tap()
        XCTAssertTrue(count.waitForExistence(timeout: 10))
        XCTAssertEqual(count.label, before)
    }

    @MainActor
    func testObservatoryReferenceFilterAndOrder() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        let observatory = app.buttons["home.observatory"]
        XCTAssertTrue(observatory.waitForExistence(timeout: 10))
        observatory.tap()
        let filter = app.buttons["observatory.filter"]
        let order = app.buttons["observatory.order"]
        let count = app.staticTexts["observatory.visibleCount"]
        XCTAssertTrue(filter.waitForExistence(timeout: 10))
        XCTAssertTrue(count.waitForExistence(timeout: 10))
        XCTAssertEqual(count.label, "15 件表示")
        filter.tap()
        let reference = app.buttons["参考地点"]
        XCTAssertTrue(reference.waitForExistence(timeout: 5))
        reference.tap()
        XCTAssertEqual(count.label, "13 件表示")
        XCTAssertTrue(app.staticTexts["observatory.referenceNote"].exists)
        order.tap()
        let dated = app.buttons["発見日順"]
        XCTAssertTrue(dated.waitForExistence(timeout: 5))
        dated.tap()
        XCTAssertEqual(count.label, "13 件表示")
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "observatory-reference-filter"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        filter.tap()
        app.buttons["すべて"].tap()
        XCTAssertEqual(count.label, "15 件表示")
        XCTAssertFalse(app.staticTexts["observatory.referenceNote"].exists)
    }

    @MainActor
    func testLargeTextHomeNavigationRemainsReachable() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-jumpon-ui-large-text"]
        app.launch()
        let start = app.buttons["home.start"]
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        XCTAssertTrue(start.isHittable)
        let mapHeading = app.staticTexts["home.accessibleMap"]
        let help = app.buttons["home.help"]
        let history = app.buttons["home.history"]
        for _ in 0..<4 where !history.isHittable { app.swipeUp() }
        XCTAssertTrue(history.isHittable)
        XCTAssertTrue(mapHeading.exists)
        XCTAssertTrue(start.isHittable)
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = "large-text-home"
        picture.lifetime = .keepAlways
        add(picture)
        history.tap()
        XCTAssertTrue(app.navigationBars["プレイ記録"].waitForExistence(timeout: 10))
        app.buttons["閉じる"].tap()
        for _ in 0..<4 where !help.isHittable { app.swipeDown() }
        XCTAssertTrue(help.isHittable)
        help.tap()
        XCTAssertTrue(app.navigationBars["遊び方"].waitForExistence(timeout: 10))
        app.buttons["閉じる"].tap()
        XCTAssertTrue(start.isHittable)
        start.tap()
        let jump = app.buttons["play.jump"]
        let finish = app.buttons["play.finish"]
        XCTAssertTrue(jump.waitForExistence(timeout: 10))
        XCTAssertTrue(jump.isHittable)
        XCTAssertTrue(finish.isHittable)
        let play = XCTAttachment(screenshot: app.screenshot())
        play.name = "large-text-play"
        play.lifetime = .keepAlways
        add(play)
        finish.tap()
        let retry = app.buttons["result.retry"]
        XCTAssertTrue(retry.waitForExistence(timeout: 10))
        XCTAssertTrue(retry.isHittable)
        let percent = app.staticTexts["result.progressPercent"]
        for _ in 0..<4 where !percent.isHittable { app.swipeUp() }
        XCTAssertTrue(percent.isHittable)
        XCTAssertEqual(percent.label, "0%")
        XCTAssertTrue(retry.isHittable)
        let result = XCTAttachment(screenshot: app.screenshot())
        result.name = "large-text-result"
        result.lifetime = .keepAlways
        add(result)
        let back = app.buttons["result.map"]
        for _ in 0..<5 where !back.isHittable { app.swipeUp() }
        XCTAssertTrue(back.isHittable)
        back.tap()
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        XCTAssertTrue(start.isHittable)
    }

    @MainActor
    func testGuideCanTryThreeExamplesWithoutGameRecord() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        let history = app.buttons["home.history"]
        XCTAssertTrue(history.waitForExistence(timeout: 10))
        history.tap()
        let count = app.staticTexts["history.todayCount"]
        XCTAssertTrue(count.waitForExistence(timeout: 10))
        let before = count.label
        app.buttons["閉じる"].tap()
        let help = app.buttons["home.help"]
        XCTAssertTrue(help.waitForExistence(timeout: 10))
        help.tap()
        let tried = app.staticTexts["practice.examplesCount"]
        XCTAssertTrue(tried.waitForExistence(timeout: 10))
        for (index, grade) in ["MISS", "GOOD", "PERFECT"].enumerated() {
            let example = app.buttons["practice.example.\(grade)"]
            for _ in 0..<3 where !example.isHittable { app.swipeUp() }
            XCTAssertTrue(example.waitForExistence(timeout: 10))
            example.tap()
            let tryButton = app.buttons["practice.exampleTry"]
            for _ in 0..<3 where !tryButton.isHittable { app.swipeUp() }
            XCTAssertTrue(tryButton.waitForExistence(timeout: 10))
            tryButton.tap()
            XCTAssertEqual(tried.label, "試した判定：\(index + 1) / 3")
        }
        XCTAssertTrue(app.descendants(matching: .any)["practice.examplesComplete"].firstMatch.waitForExistence(timeout: 10))
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "three-examples"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        app.buttons["閉じる"].tap()
        XCTAssertTrue(history.waitForExistence(timeout: 10))
        history.tap()
        XCTAssertTrue(count.waitForExistence(timeout: 10))
        XCTAssertEqual(count.label, before)
    }

    @MainActor
    func testSlowPracticeDoesNotChangeHistory() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        let history = app.buttons["home.history"]
        XCTAssertTrue(history.waitForExistence(timeout: 10))
        history.tap()
        let count = app.staticTexts["history.todayCount"]
        XCTAssertTrue(count.waitForExistence(timeout: 10))
        let before = count.label
        app.buttons["閉じる"].tap()

        let help = app.buttons["home.help"]
        XCTAssertTrue(help.waitForExistence(timeout: 10))
        help.tap()
        let slow = app.buttons["ゆっくり（4秒）"]
        for _ in 0..<3 where !slow.isHittable { app.swipeUp() }
        XCTAssertTrue(slow.waitForExistence(timeout: 10))
        slow.tap()
        let start = app.buttons["practice.start"]
        for _ in 0..<3 where !start.isHittable { app.swipeUp() }
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        start.tap()
        let tap = app.buttons["practice.tap"]
        for _ in 0..<3 where !tap.isHittable { app.swipeUp() }
        XCTAssertTrue(tap.waitForExistence(timeout: 10))
        tap.tap()
        XCTAssertTrue(app.staticTexts["practice.result"].waitForExistence(timeout: 10))
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "practice-screen"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        app.buttons["閉じる"].tap()
        XCTAssertTrue(history.waitForExistence(timeout: 10))
        history.tap()
        XCTAssertTrue(count.waitForExistence(timeout: 10))
        XCTAssertEqual(count.label, before)
    }

    @MainActor
    func testHapticPreferencePersistsWithoutChangingGameHistory() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        let history = app.buttons["home.history"]
        XCTAssertTrue(history.waitForExistence(timeout: 10))
        history.tap()
        let count = app.staticTexts["history.todayCount"]
        XCTAssertTrue(count.waitForExistence(timeout: 10))
        let before = count.label
        app.buttons["閉じる"].tap()

        let help = app.buttons["home.help"]
        let settings = app.buttons["settings.jump"]
        let vibration = app.switches["settings.haptics"]
        let description = app.staticTexts["settings.hapticsDescription"]
        func openSettings() {
            XCTAssertTrue(help.waitForExistence(timeout: 10))
            help.tap()
            XCTAssertTrue(settings.waitForExistence(timeout: 10))
            settings.tap()
            XCTAssertTrue(vibration.waitForExistence(timeout: 10))
            XCTAssertTrue(vibration.isHittable)
            XCTAssertTrue(description.waitForExistence(timeout: 5))
        }
        openSettings()
        let original = vibration.value as? String
        XCTAssertTrue(original == "0" || original == "1")
        let changed = original == "1" ? "0" : "1"
        vibration.tap()
        XCTAssertEqual(vibration.value as? String, changed)
        XCTAssertTrue(description.label.contains(changed == "0" ? "画面表示だけ" : "振動でも"))
        app.terminate()
        app.launch()
        openSettings()
        XCTAssertEqual(vibration.value as? String, changed)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "settings-persisted"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        vibration.tap()
        XCTAssertEqual(vibration.value as? String, original)
        app.buttons["閉じる"].tap()
        history.tap()
        XCTAssertTrue(count.waitForExistence(timeout: 10))
        XCTAssertEqual(count.label, before)
    }

}
