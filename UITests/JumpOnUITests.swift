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
        let play = XCTAttachment(screenshot: app.screenshot())
        play.name = "play-screen"
        play.lifetime = .keepAlways
        add(play)
        app.buttons["play.finish"].tap()
        XCTAssertTrue(app.staticTexts["result.outcome"].waitForExistence(timeout: 10))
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
    }
}
