import XCTest

/// A paced tour of the app in offline demo mode, for recording a backup demo video.
/// Skipped in normal test runs. Record with docs/demo/record_walkthrough.sh, which sets
/// RECORD_WALKTHROUGH=1 and captures the Simulator screen while this runs.
final class DemoWalkthrough: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["RECORD_WALKTHROUGH"] == "1",
                          "Only runs when recording the demo video")
        continueAfterFailure = true   // a missed step shouldn't end the recording
        app = XCUIApplication()
        app.launchArguments = ["-skipSignIn", "-resetShelfPreferences", "-resetLearningPreferences"]
        // The recording script has already opened the app on House. activate() picks it up
        // instead of relaunching, so the video never shows the app quitting and reopening.
        app.activate()
    }

    private func pause(_ seconds: Double) { Thread.sleep(forTimeInterval: seconds) }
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
    private func back() { app.navigationBars.buttons.firstMatch.tap(); pause(0.8) }

    func testRecordWalkthrough() {
        print("WALKTHROUGH_START")
        pause(0.8)
        // 1. House: what needs me today. Water one plant (watering-can animation).
        pause(1.4)
        let water = app.buttons["Water Pothos"]
        if water.waitForExistence(timeout: 3) { water.tap() }
        pause(1.9)
        app.swipeUp()
        pause(1.4)                         // room cards with mini shelves

        // 2. A room: oak shelves, then home-screen style rearranging.
        let room = element("room-tile-Living Room")
        reveal(room)
        room.tap()
        pause(1.4)
        let edit = element("edit-shelves")
        if edit.waitForExistence(timeout: 3) { edit.tap() }
        pause(1.4)                         // plants wiggle
        let fern = labelled("Fern"), zz = labelled("ZZ")
        if fern.exists && zz.exists { fern.press(forDuration: 0.3, thenDragTo: zz) }
        pause(1.1)
        if edit.exists { edit.tap() }
        pause(0.8)

        // 3. Plant card → its field guide: plate, an anatomy label, Watering at a glance.
        app.staticTexts["Monstera"].firstMatch.tap()
        pause(1.4)
        let guide = element("plant-field-guide-link")
        reveal(guide, swipes: 3)
        guide.tap()
        pause(1.4)
        let marker = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'anatomy-marker-'")).firstMatch
        if marker.exists { marker.tap() }
        pause(1.4)
        let watering = element("guide-lesson-water")
        reveal(watering)
        watering.tap()
        pause(2.2)                           // at-a-glance card
        back(); back(); back()             // lesson → guide → plant → room
        back()                             // room → House

        // 4. Calendar.
        app.tabBars.buttons["Calendar"].tap()
        pause(1.9)

        // 5. Learn: today's lesson, then pests & problems.
        app.tabBars.buttons["Learn"].tap()
        pause(1.4)
        let lesson = element("learn-read-today")
        if lesson.waitForExistence(timeout: 3) { lesson.tap() }
        pause(1.1)
        app.swipeUp()
        pause(0.8)
        app.swipeUp()
        pause(1.4)                         // "Lesson read" + Next lesson
        back()
        let pests = element("pest-guide-entry")
        if pests.exists { pests.tap() }
        pause(1.1)
        app.swipeUp()
        pause(1.4)
        back()

        // 6. Settings: reminders as day chips, rooms, plant requests.
        app.tabBars.buttons["Settings"].tap()
        pause(1.9)
        app.tabBars.buttons["House"].tap()
        pause(1.5)
        print("WALKTHROUGH_END")
        pause(3)   // still on House while the script stops the recording
    }
}
