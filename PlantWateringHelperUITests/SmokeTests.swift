import XCTest

/// Taps through the app the way an impatient user would, to catch crashes (like the
/// SwiftUI List layout crashes from Nov 12) in a test run instead of in someone's hands.
/// Runs in offline demo mode (`-skipSignIn`): sample data, no network, no permission prompts.
final class SmokeTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-skipSignIn", "-resetShelfPreferences", "-resetLearningPreferences", "-hideTips"]
        app.launch()
    }

    // MARK: Helpers

    private func assertStillRunning(_ step: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(app.state, .runningForeground, "App stopped running after: \(step)", file: file, line: line)
    }

    private func tab(_ name: String) {
        app.tabBars.buttons[name].tap()
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any)[id].firstMatch
    }

    /// House's + is a menu (plant or room); this opens Add plant through it.
    private func openAddPlant() {
        tab("House")
        element("house-add-menu").tap()
        app.buttons["Add plant"].tap()
    }

    private func button(containing text: String) -> XCUIElement {
        app.buttons.containing(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    // MARK: Tests

    func testSwitchingTabsRapidly() {
        for _ in 0..<6 {
            for name in ["Calendar", "Settings", "House", "Learn", "House"] { tab(name) }
        }
        assertStillRunning("switching tabs")
    }

    /// The crash the user hit: flipping reminder days in Settings (now day chips), plus setting
    /// one time for every day.
    func testFlippingEveryReminderDayRapidly() {
        tab("Settings")
        let days = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
        for round in 0..<3 {
            for day in days {
                let chip = element("reminder-day-\(day)")
                XCTAssertTrue(chip.waitForExistence(timeout: 3), "No chip for \(day)")
                let before = chip.value as? String
                chip.tap()
                XCTAssertNotEqual(chip.value as? String, before, "\(day) chip didn't change (round \(round))")
            }
        }
        // Flip one back and forth as fast as possible.
        let wednesday = element("reminder-day-Wednesday")
        for _ in 0..<10 { wednesday.tap() }
        assertStillRunning("flipping reminder days")

        // One time for every day replaces "Varies".
        element("reminder-time").tap()
        app.buttons["Save"].tap()
        XCTAssertFalse(element("reminder-time").label.contains("Varies"))
        element("reminder-times-by-day").tap()
        XCTAssertTrue(app.navigationBars["Times by day"].waitForExistence(timeout: 3))
        assertStillRunning("reminder time")
    }

    /// The other crash: tapping around the Calendar and changing months.
    func testCalendarDaysAndMonthsRapidly() {
        tab("Calendar")
        XCTAssertTrue(element("calendar-day-1").waitForExistence(timeout: 3))
        for _ in 0..<3 {
            for day in [1, 12, 18, 25, 7, 30, 15] {
                let cell = element("calendar-day-\(day)")
                if cell.exists { cell.tap() }
            }
            app.buttons["Next month"].tap()
            element("calendar-day-15").tap()
            app.buttons["Next month"].tap()
            app.buttons["Previous month"].tap()
            app.buttons["Previous month"].tap()
            app.buttons["Previous month"].tap()
            element("calendar-day-1").tap()
            app.buttons["Next month"].tap()
        }
        assertStillRunning("calendar taps")
    }

    /// Water (with the pour animation), postpone by swipe, and open the long-press menu.
    func testNeedsWaterActions() {
        tab("House")
        let waterPothos = app.buttons["Water Pothos"]
        XCTAssertTrue(waterPothos.waitForExistence(timeout: 3))
        waterPothos.tap()
        // While the pour plays, a second tap should be ignored, not crash.
        app.buttons["Water Monstera"].tap()
        XCTAssertTrue(waterPothos.waitForNonExistence(timeout: 6), "Pothos didn't leave Needs Water")

        let snake = app.staticTexts["Snake plant"].firstMatch
        XCTAssertTrue(snake.waitForExistence(timeout: 3))
        snake.swipeLeft()
        let postpone = app.buttons["Postpone"].firstMatch
        XCTAssertTrue(postpone.waitForExistence(timeout: 3), "Swipe didn't reveal Postpone")
        postpone.tap()
        XCTAssertTrue(app.buttons["Cancel"].waitForExistence(timeout: 3))
        app.buttons["Cancel"].tap()

        snake.press(forDuration: 1.0)
        let menuPostpone = app.buttons["Postpone…"]
        if menuPostpone.waitForExistence(timeout: 3) { menuPostpone.tap() }
        if app.buttons["Cancel"].waitForExistence(timeout: 3) { app.buttons["Cancel"].tap() }

        // Water everything left, so the list flips to "All caught up".
        for name in ["Monstera", "Snake plant"] {
            let water = app.buttons["Water \(name)"]
            if water.waitForExistence(timeout: 6) {
                water.tap()
                _ = water.waitForNonExistence(timeout: 6)
            }
        }
        XCTAssertTrue(app.staticTexts["All caught up"].waitForExistence(timeout: 6))
        assertStillRunning("needs-water actions")
    }

    /// Room → plant → history menu → edit form → icon grid, then delete a plant.
    func testPlantDetailEditAndDelete() {
        tab("House")
        element("room-tile-Living Room").tap()
        let fern = app.staticTexts["Fern"].firstMatch
        XCTAssertTrue(fern.waitForExistence(timeout: 3))
        fern.tap()

        // Care History ••• menu → Edit watering → Cancel
        let options = app.buttons["Options"].firstMatch
        XCTAssertTrue(options.waitForExistence(timeout: 3))
        options.tap()
        app.buttons["Edit"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Cancel"].waitForExistence(timeout: 3))
        app.buttons["Cancel"].tap()

        // Edit Plant → See all icons → pick one → Save
        app.buttons["Plant options"].tap()
        app.buttons["Edit Plant"].tap()
        let seeAll = button(containing: "See all")
        XCTAssertTrue(seeAll.waitForExistence(timeout: 3))
        seeAll.tap()
        let monstera = app.buttons["Monstera"].firstMatch
        XCTAssertTrue(monstera.waitForExistence(timeout: 3))
        monstera.tap()
        app.buttons["Save"].tap()

        // Delete it → back to the room list
        app.buttons["Plant options"].tap()
        app.buttons["Delete Plant"].tap()
        let confirm = app.buttons["Delete Plant"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 3))
        confirm.tap()
        XCTAssertTrue(app.staticTexts["Fern"].waitForNonExistence(timeout: 5))
        assertStillRunning("plant detail edit/delete")
    }

    /// Add Plant: typing a name auto-picks an icon and scrolls the strip.
    func testAddPlantWithTypedName() {
        openAddPlant()
        let name = app.textFields["Name"]
        XCTAssertTrue(name.waitForExistence(timeout: 3))
        name.tap()
        name.typeText("Peace lily")
        app.textFields["Plant type (optional)"].tap()
        app.textFields["Plant type (optional)"].typeText("Spathiphyllum")
        app.buttons["Save"].tap()
        XCTAssertTrue(element("house-add-menu").waitForExistence(timeout: 3))
        assertStillRunning("adding a plant")
    }

    /// Rooms CRUD in Settings: add, then delete (plants move to No Room).
    func testAddAndDeleteRoom() {
        tab("Settings")
        let rooms = element("settings-rooms")   // below the fold on taller layouts
        for _ in 0..<5 where !(rooms.exists && rooms.isHittable) { app.swipeUp() }
        rooms.tap()
        app.buttons["Add room"].tap()
        // Rooms are one of the fixed types; the name follows the type.
        let preset = element("room-kind-other")
        XCTAssertTrue(preset.waitForExistence(timeout: 3))
        for _ in 0..<4 where !preset.isHittable { app.swipeUp() }
        preset.tap()
        element("save-room").tap()
        XCTAssertTrue(app.staticTexts["Other Space"].waitForExistence(timeout: 3))

        let office = app.staticTexts["Office"].firstMatch
        XCTAssertTrue(office.waitForExistence(timeout: 3))
        app.cells.containing(.staticText, identifier: "Office").firstMatch.swipeLeft()
        let delete = app.buttons["Delete"].firstMatch
        XCTAssertTrue(delete.waitForExistence(timeout: 3), "Swipe didn't reveal Delete")
        delete.tap()
        app.buttons["Delete Room"].tap()
        XCTAssertTrue(office.waitForNonExistence(timeout: 3))
        assertStillRunning("rooms CRUD")
    }

    /// Regression: tapping the House tab while deep in a plant must pop to House and stay there
    /// (a launch shortcut used to re-push the plant every time House reappeared).
    func testHouseTabPopsToRootAndStays() {
        app.terminate()
        app.launchArguments = ["-skipSignIn", "-hideTips", "-openRoom", "Living Room", "-openPlant", "Fern"]
        app.launch()
        XCTAssertTrue(app.navigationBars["Fern"].waitForExistence(timeout: 5))
        tab("House")
        XCTAssertTrue(app.navigationBars["House"].waitForExistence(timeout: 3))
        sleep(2)   // the bug re-pushed the plant a moment later
        XCTAssertTrue(app.navigationBars["House"].exists, "Bounced back to the plant after tapping House")
        XCTAssertFalse(app.navigationBars["Fern"].exists)
    }

    /// Field Guide: browse → species → tap an anatomy label → open a lesson → zoom viewer.
    func testFieldGuideAnatomyAndLessons() {
        tab("Learn")
        let entry = element("field-guide-entry")   // at the bottom of Learn
        for _ in 0..<4 where !entry.isHittable { app.swipeUp() }
        entry.tap()
        let tile = element("guide-species-peace-lily")
        XCTAssertTrue(tile.waitForExistence(timeout: 3))
        tile.tap()

        let spathe = element("anatomy-marker-spathe")
        XCTAssertTrue(spathe.waitForExistence(timeout: 3))
        spathe.tap()
        XCTAssertTrue(app.staticTexts["1. Spathe"].waitForExistence(timeout: 3), "Tapping a label didn't show its name")
        element("anatomy-marker-spadix").tap()
        XCTAssertTrue(app.staticTexts["2. Spadix"].waitForExistence(timeout: 3))
        // The parts list selects the same label as the markers.
        let chip = element("anatomy-chip-leaf-blade")
        for _ in 0..<3 where !chip.isHittable { app.swipeUp() }
        chip.tap()
        XCTAssertTrue(app.staticTexts["4. Leaf blade"].waitForExistence(timeout: 3))

        // Full-screen zoom viewer
        button(containing: "Enlarge").tap()
        let done = app.buttons["Done"]
        XCTAssertTrue(done.waitForExistence(timeout: 3))
        app.images.firstMatch.pinch(withScale: 2.5, velocity: 2)
        element("guide-fit-image").tap()
        app.images.firstMatch.doubleTap()
        done.tap()

        // The Watering lesson has readable content.
        app.swipeUp()
        button(containing: "Watering").tap()
        XCTAssertTrue(element("guide-lesson-body").waitForExistence(timeout: 3))
        assertStillRunning("field guide")
    }

    /// Plant health lesson: plate markers and chips open symptom cards; zoom viewer works.
    func testPlantHealthLesson() {
        tab("Learn")
        let entry = element("field-guide-entry")
        for _ in 0..<4 where !entry.isHittable { app.swipeUp() }
        entry.tap()
        let tile = element("guide-species-pothos")
        for _ in 0..<4 where !tile.isHittable { app.swipeUp() }
        tile.tap()
        let lesson = button(containing: "Plant health")
        for _ in 0..<4 where !lesson.isHittable { app.swipeUp() }
        lesson.tap()

        XCTAssertTrue(element("health-not-a-diagnosis").waitForExistence(timeout: 3))
        let marker = element("anatomy-marker-yellowing")
        XCTAssertTrue(marker.waitForExistence(timeout: 3))
        marker.tap()
        XCTAssertTrue(app.staticTexts["2. Yellowing leaves"].waitForExistence(timeout: 3), "Marker didn't open its card")
        XCTAssertTrue(app.staticTexts["What to check"].exists)
        let chip = element("health-chip-healthy")
        for _ in 0..<3 where !chip.isHittable { app.swipeUp() }
        chip.tap()
        XCTAssertTrue(app.staticTexts["Healthy reference"].waitForExistence(timeout: 3))

        let enlarge = element("health-enlarge")
        for _ in 0..<3 where !enlarge.isHittable { app.swipeUp() }
        enlarge.tap()
        let done = app.buttons["Done"]
        XCTAssertTrue(done.waitForExistence(timeout: 3))
        app.images.firstMatch.doubleTap()
        done.tap()
        let normal = element("health-normal-variation")
        for _ in 0..<4 where !normal.isHittable { app.swipeUp() }
        XCTAssertTrue(normal.exists)
        assertStillRunning("plant health lesson")
    }

    /// Plant detail links to its Field Guide entry.
    func testPlantDetailLinksToFieldGuide() {
        tab("House")
        element("room-tile-Living Room").tap()
        let monstera = app.staticTexts["Monstera"].firstMatch
        XCTAssertTrue(monstera.waitForExistence(timeout: 3))
        monstera.tap()
        let link = element("plant-field-guide-link")   // info button under the plant's name
        XCTAssertTrue(link.waitForExistence(timeout: 3))
        link.tap()
        XCTAssertTrue(element("anatomy-marker-fenestrations").waitForExistence(timeout: 3))
        assertStillRunning("plant detail → field guide")
    }

    /// Regression (has broken more than once): plant → Field guide → a care lesson must open and
    /// stay open, not bounce back to the guide. Checks Light, then back, then Water.
    func testGuideLessonsOpenFromPlantDetail() {
        tab("House")
        element("room-tile-Living Room").tap()
        let monstera = app.staticTexts["Monstera"].firstMatch
        XCTAssertTrue(monstera.waitForExistence(timeout: 3))
        monstera.tap()
        let link = element("plant-field-guide-link")
        for _ in 0..<3 {
            if link.exists && link.isHittable { break }
            app.swipeUp()
        }
        link.tap()
        for kind in ["light", "water"] {
            let row = element("guide-lesson-\(kind)")
            for _ in 0..<4 {
                if row.exists && row.isHittable { break }
                app.swipeUp()
            }
            row.tap()
            XCTAssertTrue(element("lesson-\(kind)").waitForExistence(timeout: 3), "\(kind) lesson didn't open")
            // The bug: the lesson appears, then bounces back to the guide. Give it time to bounce.
            Thread.sleep(forTimeInterval: 1.5)
            XCTAssertTrue(element("lesson-\(kind)").exists, "\(kind) lesson bounced back to the guide")
            XCTAssertFalse(app.navigationBars["Monstera"].exists, "\(kind) lesson bounced back to the guide")
            XCTAssertFalse(app.navigationBars["House"].exists, "Opening the \(kind) lesson fell back to House")
            XCTAssertTrue(element("care-at-a-glance-\(kind)").exists, "\(kind) lesson should start with its at-a-glance card")
            app.navigationBars.buttons.firstMatch.tap()   // back to the species guide
            XCTAssertTrue(app.navigationBars["Monstera"].waitForExistence(timeout: 3), "Back from \(kind) didn't return to the guide")
        }
    }

    func testDecorativeIconDoesNotOpenAnUnrelatedGuide() {
        tab("House")
        element("room-tile-Living Room").tap()
        app.staticTexts["Fern"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Fern"].waitForExistence(timeout: 3))
        let guide = element("plant-field-guide-link")
        XCTAssertTrue(guide.exists, "Every plant should retain access to the Field Guide")
        guide.tap()
        XCTAssertTrue(element("guide-needs-plant-type").waitForExistence(timeout: 3),
                      "An unmatched Fern should ask for its type, not choose an icon’s guide")
        app.buttons["Set plant type"].tap()
        XCTAssertTrue(app.navigationBars["Edit Plant"].waitForExistence(timeout: 3))
    }

    /// Open today's lesson, scroll to the end (marks it read), bookmark it; the card shows it read
    /// after switching tabs, and the library lists it under Saved for later.
    func testDailyLessonCanBeMarkedReadAndRevisited() {
        tab("Learn")
        let open = element("learn-read-today")
        XCTAssertTrue(open.waitForExistence(timeout: 3))
        open.tap()
        element("lesson-save").tap()
        let state = element("lesson-read-state")
        for _ in 0..<6 where !(state.exists && state.isHittable) { app.swipeUp() }
        XCTAssertTrue(app.staticTexts["Lesson read"].waitForExistence(timeout: 3))
        app.navigationBars.buttons.firstMatch.tap()
        tab("House")
        tab("Learn")
        XCTAssertTrue(element("learn-today-read").waitForExistence(timeout: 3))
        element("learn-library").tap()
        XCTAssertTrue(app.staticTexts["Saved for later"].waitForExistence(timeout: 3))
    }

    func testPestStudiesAreReachableFromLearn() {
        tab("Learn")
        let entry = element("pest-guide-entry")
        for _ in 0..<7 where !entry.isHittable { app.swipeUp() }
        entry.tap()
        let study = element("pest-study-mealybugs")
        XCTAssertTrue(study.waitForExistence(timeout: 3))
        study.tap()
        XCTAssertTrue(app.staticTexts["What to check"].waitForExistence(timeout: 3))
        app.navigationBars.buttons.firstMatch.tap()
        let problem = element("care-problem-too_wet")
        for _ in 0..<5 where !problem.isHittable { app.swipeUp() }
        problem.tap()
        XCTAssertTrue(app.staticTexts["Can be linked to (any of these)"].waitForExistence(timeout: 3))
    }

    func testPlantNameLimitKeepsFormOpenWithoutTruncation() {
        openAddPlant()
        let name = app.textFields["Name"]
        XCTAssertTrue(name.waitForExistence(timeout: 3))
        name.tap()
        let longName = String(repeating: "a", count: 41)
        name.typeText(longName)
        XCTAssertEqual(name.value as? String, longName)
        XCTAssertFalse(app.buttons["Save"].isEnabled)
        XCTAssertTrue(app.staticTexts["Name must be 40 characters or fewer."].exists)
        app.buttons["Cancel"].tap()
    }

    func testRoomShelvesOpenPlantsAndOfferAList() {
        tab("House")
        element("room-tile-Living Room").tap()
        XCTAssertTrue(element("room-shelves").waitForExistence(timeout: 3))
        app.staticTexts["Monstera"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Monstera"].waitForExistence(timeout: 3))
        app.navigationBars.buttons.firstMatch.tap()
        app.segmentedControls.buttons["List"].tap()
        XCTAssertTrue(element("room-plant-list").waitForExistence(timeout: 3))
        app.segmentedControls.buttons["Shelves"].tap()
        XCTAssertTrue(element("room-shelves").waitForExistence(timeout: 3))
        element("edit-shelves").tap()
        XCTAssertTrue(element("shelf-hint").waitForExistence(timeout: 3))
        element("edit-shelves").tap()
        assertStillRunning("room shelves and editing")
    }

    func testAddingFromRoomPreselectsThatRoom() {
        tab("House")
        element("room-tile-Living Room").tap()
        element("room-add-plant").tap()
        let name = app.textFields["Name"]
        XCTAssertTrue(name.waitForExistence(timeout: 3))
        name.tap()
        name.typeText("Shelf seedling")
        app.buttons["Save"].tap()
        XCTAssertTrue(app.navigationBars["Living Room"].waitForExistence(timeout: 3))
        app.segmentedControls.buttons["List"].tap()
        let plant = app.staticTexts["Shelf seedling"].firstMatch
        for _ in 0..<4 where !plant.isHittable { app.swipeUp() }
        XCTAssertTrue(plant.exists, "New plant should belong to the room it was added from")
    }

    func testSpeciesPickerCanKeepADecorativeIcon() {
        openAddPlant()
        let name = app.textFields["Name"]
        XCTAssertTrue(name.waitForExistence(timeout: 3))
        name.tap()
        name.typeText("Snake plant\n")   // return closes the keyboard so the form can scroll
        let choose = element("choose-plant-species")
        for _ in 0..<4 where !choose.isHittable { app.swipeUp() }
        choose.tap()
        let matchIcon = app.switches["match-species-icon"]
        XCTAssertTrue(matchIcon.waitForExistence(timeout: 3))
        if matchIcon.value as? String == "1" { matchIcon.tap() }
        let search = app.searchFields.firstMatch
        search.tap()
        search.typeText("Monstera")
        element("select-species-monstera").tap()
        XCTAssertEqual(app.textFields["Plant type (optional)"].value as? String, "Monstera")
        let preview = element("plant-icon-preview")
        for _ in 0..<4 where !preview.isHittable { app.swipeDown() }
        XCTAssertEqual(preview.label, "Icon: Snake plant", "Turning matching off should preserve decorative artwork")
        app.buttons["Cancel"].tap()
    }

    func testIconPickerCanExplicitlySetSpecies() {
        openAddPlant()
        let seeAll = button(containing: "See all")
        XCTAssertTrue(seeAll.waitForExistence(timeout: 3))
        seeAll.tap()
        let monstera = app.buttons["Monstera"].firstMatch
        for _ in 0..<4 where !monstera.isHittable { app.swipeUp() }
        monstera.tap()
        let species = app.textFields["Plant type (optional)"]
        for _ in 0..<4 where !species.isHittable { app.swipeUp() }
        XCTAssertEqual(species.value as? String, "Monstera")
        app.buttons["Cancel"].tap()
    }

    /// Home-screen style editing: Edit makes plants movable; dragging Fern onto the ZZ plant moves it
    /// to the second shelf.
    func testEditingShelvesMovesPlantsAcrossShelves() {
        tab("House")
        element("room-tile-Living Room").tap()
        let edit = element("edit-shelves")
        XCTAssertTrue(edit.waitForExistence(timeout: 3))
        edit.tap()
        XCTAssertTrue(app.staticTexts["Drag plants to rearrange them. Tap Done when you're finished."].waitForExistence(timeout: 3))
        let fern = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Fern'")).firstMatch
        XCTAssertTrue(fern.waitForExistence(timeout: 3))
        let startY = fern.frame.minY
        let zz = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'ZZ'")).firstMatch
        XCTAssertTrue(zz.waitForExistence(timeout: 3))
        fern.press(forDuration: 0.2, thenDragTo: zz)
        edit.tap()
        XCTAssertGreaterThan(fern.frame.minY, startY + 40, "Fern should now sit on the next shelf")
        assertStillRunning("editing shelves")
    }

    /// Search the Field Guide for a plant that isn't there, request it from the empty results
    /// (name prefilled from the search), then find it under Settings → Plant requests.
    /// Demo mode keeps the request in memory. The type picker uses the same request link.
    func testPlantRequestFromFieldGuideSearch() {
        tab("Learn")
        let guide = element("field-guide-entry")
        for _ in 0..<4 {
            if guide.exists && guide.isHittable { break }
            app.swipeUp()
        }
        guide.tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 3))
        search.tap()
        search.typeText("Bird of paradise\n")   // Return closes the keyboard so the tab bar works

        let link = app.buttons["request-plant-link"]   // under "No results"
        XCTAssertTrue(link.waitForExistence(timeout: 3))
        link.tap()
        let name = app.textFields["request-common-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 3))
        XCTAssertEqual(name.value as? String, "Bird of paradise", "Search should prefill the plant name")
        app.buttons["send-plant-request"].tap()
        XCTAssertTrue(element("plant-request-sent").waitForExistence(timeout: 5))
        app.buttons["Done"].tap()
        XCTAssertTrue(element("plant-request-sent").waitForNonExistence(timeout: 3))

        tab("Settings")
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 3))
        let requests = element("settings-plant-requests")
        for _ in 0..<5 {
            if requests.exists && requests.isHittable { break }
            app.swipeUp()
        }
        requests.tap()
        // Each request row reads as one item: "Bird of paradise, Received, Sent …".
        let row = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS 'Bird of paradise' AND label CONTAINS 'Received'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 3))
    }

    /// Seeded random tapping across House, Calendar and Settings (Learn is skipped because
    /// "Read more" leaves the app for Safari).
    func testRandomTapping() {
        var rng = SeededGenerator(seed: 8)
        let tabs = ["House", "Calendar", "Settings"]
        for step in 0..<100 {
            if step % 15 == 0 {
                // Get back to a tab bar if a sheet or alert is up, then switch tabs.
                for label in ["Cancel", "Done", "OK"] where app.buttons[label].exists {
                    app.buttons[label].firstMatch.tap()
                }
                if app.buttons["Sign in with Google"].exists { app.buttons["Sign in with Google"].tap() }
                if app.tabBars.buttons[tabs[0]].exists {
                    tab(tabs[Int.random(in: 0..<tabs.count, using: &rng)])
                }
            }
            // Every 5th tap, close any alert or confirmation dialog. (Querying the screen on
            // every tap floods the log and crashes Apple's UI-test framework, not the app.)
            if step % 5 == 0 {
                let alert = app.alerts.firstMatch
                if alert.exists { alert.buttons.element(boundBy: alert.buttons.count - 1).tap() }
                let sheet = app.sheets.firstMatch
                if sheet.exists, sheet.buttons["Cancel"].exists { sheet.buttons["Cancel"].tap() }
            }
            let x = Double.random(in: 0.05...0.95, using: &rng)
            let y = Double.random(in: 0.12...0.86, using: &rng)
            app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)).tap()
            if step % 10 == 9 {
                XCTAssertEqual(app.state, .runningForeground, "App stopped running at random tap \(step)")
            }
        }
    }
}

/// Deterministic random numbers, so a failing random run can be replayed exactly.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed &+ 0x9E37_79B9_7F4A_7C15 }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
