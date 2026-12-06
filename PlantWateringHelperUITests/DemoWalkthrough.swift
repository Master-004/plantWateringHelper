import XCTest

/// A narrated tour of the app in offline demo mode, for recording a backup demo video.
/// Skipped in normal test runs. docs/demo/record_walkthrough.sh sets RECORD_WALKTHROUGH=1,
/// passes each voice-over line's length as NARRATION_<SCENE> (seconds), records the Simulator,
/// and mixes the voice-over in at the SCENE markers this test prints.
final class DemoWalkthrough: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["RECORD_WALKTHROUGH"] == "1",
                          "Only runs when recording the demo video")
        continueAfterFailure = true   // a missed step shouldn't end the recording
        app = XCUIApplication()
        app.launchArguments = ["-demoSignedOut", "-resetShelfPreferences", "-resetLearningPreferences", "-showTouches", "-hideTips"]
        // The script has already opened the app on the sign-in screen; activate() picks it up rather than
        // relaunching, so the video never shows the app quitting.
        app.activate()
    }

    // MARK: Pacing

    private func pause(_ seconds: Double) { Thread.sleep(forTimeInterval: seconds) }

    /// One narrated scene: marks its start for the audio mix, runs its taps, then holds until
    /// the voice-over line has finished (or `minimum` seconds without narration).
    private func scene(_ id: String, minimum: Double = 1.8, _ actions: () -> Void = {}) {
        print("SCENE \(id)")
        let start = Date()
        actions()
        let spoken = Double(ProcessInfo.processInfo.environment["NARRATION_\(id.uppercased())"] ?? "") ?? 0
        let remaining = max(minimum, spoken + 0.5) - Date().timeIntervalSince(start)
        if remaining > 0 { pause(remaining) }
    }

    // MARK: Helpers

    private func element(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }
    private func labelled(_ prefix: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
    }
    private func reveal(_ element: XCUIElement, swipes: Int = 4) {
        for _ in 0..<swipes {
            if element.exists && element.isHittable { return }
            app.swipeUp()
        }
    }
    private func back() { app.navigationBars.buttons.firstMatch.tap(); pause(0.7) }

    // MARK: The tour

    func testRecordWalkthrough() {
        print("WALKTHROUGH_START")
        pause(0.6)

        scene("intro")
        scene("signin") {
            pause(2.0)
            let signIn = app.buttons["Sign in with Google"]
            if signIn.waitForExistence(timeout: 3) { signIn.tap() }
        }
        scene("water") {
            pause(0.6)
            let water = app.buttons["Water Pothos"]
            if water.waitForExistence(timeout: 3) { water.tap() }
        }
        scene("postpone") {
            pause(0.6)
            let snake = app.staticTexts["Snake plant"].firstMatch
            if snake.waitForExistence(timeout: 3) { snake.swipeLeft() }
            pause(0.8)
            let swipePostpone = app.buttons["Postpone"].firstMatch
            if swipePostpone.waitForExistence(timeout: 2) { swipePostpone.tap() }
            pause(1.2)
            let increment = app.steppers.firstMatch.buttons["Increment"]
            if increment.waitForExistence(timeout: 2) { increment.tap() }
            pause(1.0)
            app.navigationBars.buttons["Postpone"].tap()
        }
        scene("addroom") {
            element("house-add-menu").tap()
            pause(0.8)
            // The menu item, not the dashed "Add room" card that shares its name.
            app.buttons.matching(NSPredicate(format: "label == 'Add room' AND identifier != 'house-add-room'")).firstMatch.tap()
            pause(1.2)
            let sunroom = element("room-kind-sunroom")
            if sunroom.waitForExistence(timeout: 3) { sunroom.tap() }
            pause(1.2)
            element("save-room").tap()
        }
        scene("addplant") {
            element("house-add-menu").tap()
            pause(0.8)
            app.buttons.matching(NSPredicate(format: "label == 'Add plant'")).firstMatch.tap()
            let name = app.textFields["Name"]
            if name.waitForExistence(timeout: 3) {
                name.tap()
                name.typeText("Aloe vera\n")      // the icon and plant type fill in
            }
            pause(1.0)
            let room = labelled("Room")
            reveal(room, swipes: 3)
            room.tap()
            pause(0.8)
            let sunroom = app.buttons["Sunroom"].firstMatch
            if sunroom.waitForExistence(timeout: 2) { sunroom.tap() }
            pause(1.0)
            app.buttons["Save"].tap()
        }
        scene("rooms") { app.swipeUp() }
        scene("shelves") {
            let room = element("room-tile-Living Room")
            reveal(room)
            room.tap()
            pause(1.0)
            let edit = element("edit-shelves")
            if edit.waitForExistence(timeout: 3) { edit.tap() }
            pause(1.6)                                  // let the wiggle show
            let fern = labelled("Fern"), zz = labelled("ZZ")
            if fern.exists && zz.exists { fern.press(forDuration: 0.4, thenDragTo: zz) }
            pause(0.8)
            if edit.exists { edit.tap() }
        }
        scene("plant") { app.staticTexts["Monstera"].firstMatch.tap() }
        scene("guide") {
            let guide = element("plant-field-guide-link")
            reveal(guide, swipes: 3)
            guide.tap()
            pause(1.6)
            let marker = app.descendants(matching: .any)
                .matching(NSPredicate(format: "identifier BEGINSWITH 'anatomy-marker-'")).firstMatch
            if marker.exists { marker.tap() }
        }
        scene("glance") {
            let watering = element("guide-lesson-water")
            reveal(watering)
            watering.tap()
        }
        back(); back(); back(); back()                 // lesson → guide → plant → room → House

        scene("calendar") { app.tabBars.buttons["Calendar"].tap() }
        scene("learn") {
            app.tabBars.buttons["Learn"].tap()
            pause(0.8)
            let lesson = element("learn-read-today")
            if lesson.waitForExistence(timeout: 3) { lesson.tap() }
            pause(1.4)
            app.swipeUp()
            pause(0.6)
            app.swipeUp()
        }
        back()
        scene("pests") {
            let pests = element("pest-guide-entry")
            if pests.exists { pests.tap() }
            pause(1.4)
            app.swipeUp()
        }
        back()
        scene("settings") {
            app.tabBars.buttons["Settings"].tap()
            pause(1.0)
            element("reminder-time").tap()
            pause(1.0)
            let wheels = app.pickerWheels
            if wheels.firstMatch.waitForExistence(timeout: 2) {
                wheels.element(boundBy: 0).adjust(toPickerWheelValue: "8")
                if wheels.count > 1 { wheels.element(boundBy: 1).adjust(toPickerWheelValue: "00") }
                if wheels.count > 2 { wheels.element(boundBy: 2).adjust(toPickerWheelValue: "AM") }
            }
            pause(0.8)
            app.navigationBars.buttons["Save"].tap()
            pause(1.0)
            let saturday = element("reminder-day-Saturday")
            if saturday.exists { saturday.tap() }
        }
        scene("delete") {
            app.tabBars.buttons["House"].tap()
            pause(0.8)
            let room = element("room-tile-Sunroom")
            reveal(room)
            room.tap()
            pause(1.0)
            app.staticTexts["Aloe vera"].firstMatch.tap()
            pause(1.2)
            app.buttons["Plant options"].tap()
            pause(0.6)
            app.buttons["Delete Plant"].tap()
            pause(0.8)
            app.buttons["Delete Plant"].firstMatch.tap()   // confirm
        }
        scene("outro") {
            pause(0.6)
            app.tabBars.buttons["House"].tap()
            app.swipeDown()
        }

        print("WALKTHROUGH_END")
        pause(3)   // still on House while the script stops the recording
    }
}
