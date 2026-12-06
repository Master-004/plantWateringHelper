import XCTest

/// Undo after Water / Postpone, and what a brand-new account sees.
final class UndoAndFirstRunTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func launch(_ extra: [String] = []) {
        app.launchArguments = ["-skipSignIn", "-hideTips", "-resetShelfPreferences"] + extra
        app.launch()
    }

    private func element(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    func testWateringAndPostponingCanBeUndone() {
        launch()
        let waterPothos = app.buttons["Water Pothos"]
        XCTAssertTrue(waterPothos.waitForExistence(timeout: 5))
        waterPothos.tap()
        XCTAssertTrue(app.staticTexts["Watered Pothos"].firstMatch.waitForExistence(timeout: 6))
        XCTAssertTrue(waterPothos.waitForNonExistence(timeout: 3))
        element("undo-button").tap()
        XCTAssertTrue(waterPothos.waitForExistence(timeout: 3), "Undo should put Pothos back in Check soil")
        XCTAssertTrue(element("undo-bar").waitForNonExistence(timeout: 3))

        app.staticTexts["Snake plant"].firstMatch.swipeLeft()
        app.buttons["Postpone"].firstMatch.tap()
        let confirm = app.navigationBars.buttons["Postpone"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 3))
        confirm.tap()
        let waterSnake = app.buttons["Water Snake plant"]
        XCTAssertTrue(waterSnake.waitForNonExistence(timeout: 3))
        XCTAssertTrue(element("undo-button").waitForExistence(timeout: 3))
        element("undo-button").tap()
        XCTAssertTrue(waterSnake.waitForExistence(timeout: 3), "Undo should bring the postponed plant back")
    }

    func testUndoBarGoesAwayOnItsOwn() {
        launch()
        app.buttons["Water Pothos"].tap()
        XCTAssertTrue(element("undo-bar").waitForExistence(timeout: 6))
        XCTAssertTrue(element("undo-bar").waitForNonExistence(timeout: 12))
        XCTAssertFalse(app.buttons["Water Pothos"].exists, "Watering stays logged when Undo isn't used")
    }

    func testEmptyAccountShowsOnlyTheFirstPlantPrompt() {
        launch(["-emptyAccount"])
        XCTAssertTrue(app.staticTexts["No plants yet"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Add your first plant"].exists)
        XCTAssertFalse(app.staticTexts["All caught up"].exists, "No Check soil section without plants")
        XCTAssertFalse(element("reminders-card").exists)
    }
}
