import XCTest

/// Just-in-time help (docs/3-features/JUST_IN_TIME_HELP_PLAN.md): reminders are explained before iOS asks,
/// tips appear one at a time next to what they explain, and each retires once it's learned.
final class TipsTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func launch(_ extra: [String]) {
        app.launchArguments = ["-skipSignIn", "-resetShelfPreferences"] + extra
        app.launch()
    }

    private func element(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }
    private func text(_ string: String) -> XCUIElement { app.staticTexts[string].firstMatch }

    func testJustInTimeTips() {
        launch(["-resetTips"])

        // The reminders card comes first; the soil tip waits until it's gone.
        XCTAssertTrue(element("reminders-card").waitForExistence(timeout: 5))
        XCTAssertFalse(text("Check the soil first").exists, "Two helpers on screen at once")
        element("reminders-card-dismiss").tap()
        XCTAssertTrue(element("reminders-card").waitForNonExistence(timeout: 3))
        XCTAssertTrue(text("Check the soil first").waitForExistence(timeout: 5))

        // Postponing once retires the soil tip and the "Swipe left" footer.
        app.navigationBars["House"].tap()   // close the popover
        let footer = text("Soil still damp? Swipe left on a plant to postpone it.")
        XCTAssertTrue(footer.exists)
        text("Snake plant").swipeLeft()
        app.buttons["Postpone"].firstMatch.tap()
        let confirm = app.navigationBars.buttons["Postpone"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 3))
        confirm.tap()
        XCTAssertTrue(footer.waitForNonExistence(timeout: 3), "Footer should retire after postponing")
        XCTAssertFalse(text("Check the soil first").exists)

        // The rearrange tip sits on Edit; using Edit retires it and the shelf hint.
        element("room-tile-Living Room").tap()
        XCTAssertTrue(text("Arrange your shelves").waitForExistence(timeout: 5))
        let edit = element("edit-shelves")
        edit.tap()
        if !app.buttons["Done"].waitForExistence(timeout: 2) { edit.tap() }   // first tap may only close the tip
        XCTAssertTrue(app.buttons["Done"].waitForExistence(timeout: 3))
        edit.tap()
        XCTAssertFalse(text("Arrange your shelves").exists)
        XCTAssertFalse(text("Touch and hold a plant to rearrange your shelves.").exists)

        // Nothing learned comes back after a relaunch.
        app.terminate()
        launch([])
        XCTAssertTrue(text("Pothos").waitForExistence(timeout: 5))
        sleep(1)
        XCTAssertFalse(element("reminders-card").exists)
        XCTAssertFalse(text("Check the soil first").exists)
        XCTAssertFalse(footer.exists)
    }
}
