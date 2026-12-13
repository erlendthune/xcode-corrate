import XCTest

final class PyramidWorkoutEditorUITests: XCTestCase {
    @MainActor
    func testHelpIncludesHistoryAndAllTemplateGuides() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        launchRunner(app)
        let menu = app.buttons["appMenu"]
        XCTAssertTrue(menu.waitForExistence(timeout: 20))
        menu.tap()
        app.buttons["menu-help"].tap()
        XCTAssertTrue(app.navigationBars["Help"].waitForExistence(timeout: 5))

        app.buttons["fartlekHistory"].tap()
        XCTAssertTrue(app.navigationBars["History of fartlek"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Gösta Holmér")).firstMatch.exists)
        app.navigationBars["History of fartlek"].buttons.element(boundBy: 0).tap()

        app.buttons["workoutTemplateGuide"].tap()
        XCTAssertTrue(app.navigationBars["Workout template guide"].waitForExistence(timeout: 5))
        scrollTo(app.staticTexts["templateEvidenceDisclaimer"], in: app)
        let references: [(String, [String])] = [
            ("Easy Recovery", ["easy-running"]),
            ("Gentle Fartlek", ["fartlek-guide"]),
            ("Zone 2 Low Aerobic", ["easy-running", "zone2-review"]),
            ("VO₂ Max Intervals", ["interval-study"]),
            ("Flat Fartlek", ["fartlek-guide"]),
            ("Classic Pyramid", ["pyramid-guide"]),
            ("Staircase", ["fartlek-guide"]),
            ("Threshold Waves", ["threshold-guide", "threshold-review"]),
            ("Zone 4 High Aerobic", ["tempo-guide", "threshold-review"])
        ]
        for (name, referenceIDs) in references {
            let heading = app.staticTexts.matching(NSPredicate(format: "label ==[c] %@", name)).firstMatch
            scrollTo(heading, in: app)
            XCTAssertTrue(heading.exists)
            for referenceID in referenceIDs {
                let link = app.descendants(matching: .any)["templateReference-\(name)-\(referenceID)"].firstMatch
                scrollTo(link, in: app)
                XCTAssertTrue(link.exists)
            }
        }
    }

    @MainActor
    func testAboutIncludesCorrateHistoryAndInspiration() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        launchRunner(app)
        let menu = app.buttons["appMenu"]
        XCTAssertTrue(menu.waitForExistence(timeout: 20))
        menu.tap()
        app.buttons["menu-about"].tap()
        XCTAssertTrue(app.navigationBars["About"].waitForExistence(timeout: 5))
        let corrateLink = app.descendants(matching: .any)["corrateAppStore"].firstMatch
        scrollTo(corrateLink, in: app)
        XCTAssertTrue(corrateLink.exists)
        let inspiration = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "exact remembered headline")).firstMatch
        scrollTo(inspiration, in: app)
        XCTAssertTrue(inspiration.exists)
    }

    @MainActor
    func testLoadPyramidWorkoutIntoRunner() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        launchRunner(app)

        for name in ["Easy Recovery", "Gentle Fartlek", "Flat Fartlek", "Classic Pyramid", "Custom workout"] {
            let picker = app.buttons["selectSession"]
            XCTAssertTrue(picker.waitForExistence(timeout: 20))
            picker.tap()
            XCTAssertTrue(app.navigationBars["Select Session"].waitForExistence(timeout: 5))
            XCTAssertTrue(app.staticTexts["Templates"].exists)
            XCTAssertFalse(app.staticTexts["Pyramid 6-3-1-3-6"].exists)

            let row = name == "Custom workout"
                ? app.buttons["createCustomPyramid"]
                : app.cells.containing(.staticText, identifier: name).firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 5))
            scrollTo(row, in: app)
            row.tap()
            let use = app.buttons["usePyramidWorkout"]
            XCTAssertTrue(use.waitForExistence(timeout: 5))
            use.tap()

            XCTAssertTrue(app.navigationBars["Fartlek"].waitForExistence(timeout: 5))
            XCTAssertTrue(app.staticTexts[name].exists)
            XCTAssertFalse(app.navigationBars["Editor"].exists)
        }
    }

    @MainActor
    func testRangeWorkoutKeepsModeWhenReopenedFromRunner() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        launchRunner(app)
        let picker = app.buttons["selectSession"]
        XCTAssertTrue(picker.waitForExistence(timeout: 20))
        picker.tap()
        let row = app.cells.containing(.staticText, identifier: "Zone 2 Low Aerobic").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        scrollTo(row, in: app)
        row.tap()
        let use = app.buttons["usePyramidWorkout"]
        XCTAssertTrue(use.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Stay in range"].exists)
        XCTAssertFalse(app.textFields.matching(NSPredicate(format: "identifier BEGINSWITH %@", "workoutRepetitions-")).firstMatch.exists)
        XCTAssertFalse(app.buttons["addPyramidBlock"].exists)
        use.tap()
        let edit = app.buttons["editCurrentWorkout"]
        XCTAssertTrue(edit.waitForExistence(timeout: 5))
        edit.tap()
        XCTAssertTrue(use.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Stay in range"].exists)
        XCTAssertFalse(app.textFields.matching(NSPredicate(format: "identifier BEGINSWITH %@", "workoutRepetitions-")).firstMatch.exists)
        XCTAssertFalse(app.buttons["addPyramidBlock"].exists)
        XCTAssertEqual(app.textFields.matching(NSPredicate(format: "identifier BEGINSWITH %@", "workoutLowerHR-")).firstMatch.value as? String, "60")
        XCTAssertEqual(app.textFields.matching(NSPredicate(format: "identifier BEGINSWITH %@", "workoutUpperHR-")).firstMatch.value as? String, "70")
    }

    @MainActor
    func testCreateAndRenameSavedWorkout() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        launchRunner(app)

        let sessionPicker = app.buttons["selectSession"]
        XCTAssertTrue(sessionPicker.waitForExistence(timeout: 20))
        sessionPicker.tap()
        XCTAssertTrue(app.navigationBars["Select Session"].waitForExistence(timeout: 5))

        let create = app.buttons["createCustomPyramid"]
        XCTAssertTrue(create.waitForExistence(timeout: 5))
        scrollTo(create, in: app)
        create.tap()

        let uniqueName = "UI Pyramid \(UUID().uuidString.prefix(8))"
        saveWorkout(named: uniqueName, in: app)
        app.navigationBars["Editor"].buttons.element(boundBy: 0).tap()

        let savedRow = app.cells.containing(.staticText, identifier: uniqueName).firstMatch
        XCTAssertTrue(savedRow.waitForExistence(timeout: 5))
        scrollTo(savedRow, in: app)
        savedRow.tap()
        let renamed = uniqueName + " Renamed"
        saveWorkout(named: renamed, in: app)
        app.navigationBars["Editor"].buttons.element(boundBy: 0).tap()

        let renamedRow = app.cells.containing(.staticText, identifier: renamed).firstMatch
        XCTAssertTrue(renamedRow.waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts[uniqueName].exists)
        scrollTo(renamedRow, in: app)
        renamedRow.swipeLeft()
        app.buttons["Delete"].firstMatch.tap()
        XCTAssertFalse(app.staticTexts[renamed].exists)
    }

    @MainActor
    func testStartupGuidePreferencePersistsAndGuideCanBeReopened() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        launchRunner(app)
        app.buttons["runnerSettings"].tap()
        let setting = app.switches["settingsShowGuideAtStartup"]
        XCTAssertTrue(setting.waitForExistence(timeout: 5))
        let originallyEnabled = setting.value as? String == "1"
        if !originallyEnabled { setting.tap() }
        app.navigationBars["Settings"].buttons["Done"].tap()
        XCTAssertTrue(app.buttons["runnerSettings"].waitForExistence(timeout: 5))

        app.terminate()
        app.launch()
        let dismissGuide = app.buttons["dismissStartupGuide"]
        XCTAssertTrue(dismissGuide.waitForExistence(timeout: 20))
        let guideSetting = app.switches["guideShowAtStartup"]
        XCTAssertEqual(guideSetting.value as? String, "1")
        guideSetting.tap()
        dismissGuide.tap()
        XCTAssertTrue(app.buttons["runnerSettings"].waitForExistence(timeout: 5))

        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["runnerSettings"].waitForExistence(timeout: 20))
        XCTAssertFalse(dismissGuide.waitForExistence(timeout: 5))
        app.buttons["runnerSettings"].tap()
        XCTAssertTrue(setting.waitForExistence(timeout: 5))
        XCTAssertEqual(setting.value as? String, "0")
        app.buttons["settingsGettingStartedGuide"].tap()
        XCTAssertTrue(app.navigationBars["Getting started"].waitForExistence(timeout: 5))
        XCTAssertEqual(guideSetting.value as? String, "0")
        app.navigationBars["Getting started"].buttons.element(boundBy: 0).tap()
        if originallyEnabled { setting.tap() }
        app.navigationBars["Settings"].buttons["Done"].tap()
    }

    @MainActor
    func testHelpIncludesGettingStartedAndGarminBroadcastInstructions() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        launchRunner(app)
        app.buttons["appMenu"].tap()
        app.buttons["menu-help"].tap()
        XCTAssertTrue(app.navigationBars["Help"].waitForExistence(timeout: 5))
        app.buttons["gettingStartedGuide"].tap()
        XCTAssertTrue(app.navigationBars["Getting started"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.switches["guideShowAtStartup"].exists)
        app.navigationBars["Getting started"].buttons.element(boundBy: 0).tap()

        let garmin = app.buttons["helpGarminSetup"]
        scrollTo(garmin, in: app)
        garmin.tap()
        let compatibility = app.staticTexts["garminBroadcastCompatibility"]
        scrollTo(compatibility, in: app)
        XCTAssertTrue(compatibility.label.contains("ANT+"))
        let automatic = app.staticTexts["garminAutomaticBroadcast"]
        scrollTo(automatic, in: app)
        XCTAssertTrue(automatic.label.contains("Broadcast During Activity"))
        XCTAssertTrue(automatic.label.contains("each activity"))
        let support = app.descendants(matching: .any)["garminBroadcastSupport"].firstMatch
        scrollTo(support, in: app)
        XCTAssertTrue(support.exists)
    }

    @MainActor
    private func launchRunner(_ app: XCUIApplication) {
        app.launch()
        XCTAssertTrue(app.navigationBars["Fartlek"].waitForExistence(timeout: 20))
        let guide = app.buttons["dismissStartupGuide"]
        if guide.waitForExistence(timeout: 5) { guide.tap() }
        XCTAssertTrue(app.buttons["appMenu"].isHittable)
    }

    @MainActor
    private func saveWorkout(named name: String, in app: XCUIApplication) {
        let field = app.textFields["pyramidWorkoutName"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        for _ in 0..<12 {
            if field.isHittable { break }
            app.swipeDown()
        }
        field.tap()
        let currentValue = field.value as? String ?? ""
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: currentValue.count))
        field.typeText(name + "\n")
        let save = app.buttons["savePyramidWorkout"]
        scrollTo(save, in: app)
        save.tap()
        let confirmation = app.descendants(matching: .any)["workoutSavedConfirmation"].firstMatch
        XCTAssertTrue(confirmation.waitForExistence(timeout: 5))
    }

    @MainActor
    private func scrollTo(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<12 {
            if element.isHittable { return }
            app.swipeUp()
        }
        XCTAssertTrue(element.isHittable)
    }
}
