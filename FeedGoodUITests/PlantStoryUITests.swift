import XCTest

final class PlantStoryUITests: XCTestCase {
    func testCombinedStoryShowsCareAndObservationAndReflectsEdits() {
        let app = XCUIApplication()
        app.launchArguments = ["FEEDGOOD_UI_TESTING"]
        app.launch()
        app.tabBars.buttons["My Plants"].tap()
        app.buttons["plants.add"].tap()
        let name = app.textFields["plants.name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5)); name.tap(); name.typeText("Story fern")
        app.buttons["plants.save"].tap()
        let row = app.descendants(matching: .any)["plants.row.Story fern"]
        XCTAssertTrue(row.waitForExistence(timeout: 5)); row.tap()
        app.buttons["plantDetail.journal"].tap()
        app.buttons["journal.story"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["story.empty"].waitForExistence(timeout: 5))
        app.buttons["story.add"].tap()
        let note = app.descendants(matching: .any)["journal.note"]
        XCTAssertTrue(note.waitForExistence(timeout: 5)); note.tap(); note.typeText("A small change noticed")
        app.buttons["journal.save"].tap()
        XCTAssertTrue(app.staticTexts["A small change noticed"].waitForExistence(timeout: 5))
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "story.edit.")).firstMatch.tap()
        let edit = app.descendants(matching: .any)["journal.note"]
        XCTAssertTrue(edit.waitForExistence(timeout: 5)); edit.tap(); edit.typeText("More: ")
        let expected = (edit.value as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        XCTAssertTrue(expected.contains("A small change noticed")); XCTAssertTrue(expected.contains("More:"))
        app.buttons["journal.save"].tap()
        XCTAssertTrue(app.staticTexts[expected].waitForExistence(timeout: 5))
        // Return via the existing source screens to record care, then revisit the projection.
        app.tabBars.buttons["My Plants"].tap()
        let returnRow = app.descendants(matching: .any)["plants.row.Story fern"]
        XCTAssertTrue(returnRow.waitForExistence(timeout: 5)); returnRow.tap()
        XCTAssertTrue(app.buttons["plantDetail.care"].waitForExistence(timeout: 5))
        app.buttons["plantDetail.care"].tap()
        app.buttons["care.add"].tap()
        app.buttons["care.taskSave"].tap()
        let careSavePreview = app.alerts["Review care changes"]
        XCTAssertTrue(careSavePreview.waitForExistence(timeout: 5))
        careSavePreview.buttons["Save changes"].tap()
        let recordCare = app.buttons["care.complete.Watering"]
        XCTAssertTrue(recordCare.waitForExistence(timeout: 5))
        // The care routine section sits below the guidance and reminder sections.
        // Explicitly scroll the List until the row is on-screen; XCTest's implicit
        // scroll-to-visible can return a {-1, -1} hit point for this nested button.
        for _ in 0..<5 {
            if recordCare.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(recordCare.isHittable, "The Watering record-care button should be visible before tapping.")
        recordCare.tap()
        let careNote = app.textFields["care.note"]
        XCTAssertTrue(careNote.waitForExistence(timeout: 5)); careNote.tap(); careNote.typeText("Checked before recording")
        app.buttons["care.recordSave"].tap()
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.buttons["plantDetail.journal"].tap()
        app.buttons["journal.story"].tap()
        XCTAssertTrue(app.staticTexts["Recorded care"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Checked before recording"].exists)
        XCTAssertTrue(app.staticTexts[expected].exists)
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = "SIMULATOR - Plant story combines care and journal"
        image.lifetime = .keepAlways; add(image)
    }
    func testPlantCheckInCanBeCapturedEditedAndDeletedFromStory() {
        let app = XCUIApplication()
        app.launchArguments = ["FEEDGOOD_UI_TESTING"]
        app.launch()
        app.tabBars.buttons["My Plants"].tap()
        app.buttons["plants.add"].tap()
        let name = app.textFields["plants.name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Check-in fern")
        app.buttons["plants.save"].tap()

        let plantRow = app.descendants(matching: .any)["plants.row.Check-in fern"]
        XCTAssertTrue(plantRow.waitForExistence(timeout: 5))
        plantRow.tap()
        app.buttons["plantDetail.addCheckIn"].tap()

        let yellowing = app.descendants(matching: .any)["checkIn.sign.yellowing"].firstMatch
        XCTAssertTrue(yellowing.waitForExistence(timeout: 5))
        yellowing.tap()
        let note = app.descendants(matching: .any)["checkIn.note"].firstMatch
        XCTAssertTrue(note.waitForExistence(timeout: 5))
        note.tap()
        note.typeText("A few lower leaves look pale")
        app.buttons["checkIn.save"].tap()

        // The check-in editor sheet dismisses with an animation. While it still covers
        // the detail view, the journal row exists in the tree with a frame but has no
        // hittable point, and swipes land on the sheet instead of the list. Wait for
        // the editor to be fully gone before scrolling to the row.
        XCTAssertTrue(app.buttons["checkIn.save"].waitForNonExistence(timeout: 5), "The check-in editor should be dismissed after saving.")

        // XCTest's implicit scroll-to-visible can return a {-1, -1} hit point for this
        // nested button. Explicitly scroll the detail view until the row is on-screen,
        // as in the combined-story test above.
        let journalButton = app.buttons["plantDetail.journal"]
        XCTAssertTrue(journalButton.waitForExistence(timeout: 5))
        for _ in 0..<5 {
            if journalButton.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(journalButton.isHittable, "The Plant journal button should be visible before tapping.")
        journalButton.tap()
        app.buttons["journal.story"].tap()
        XCTAssertTrue(app.staticTexts["Plant check-in · observation"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Yellowing"].exists)
        XCTAssertTrue(app.staticTexts["A few lower leaves look pale"].exists)

        let edit = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "story.checkIn.edit.")).firstMatch
        XCTAssertTrue(edit.waitForExistence(timeout: 5))
        edit.tap()
        let wilting = app.descendants(matching: .any)["checkIn.sign.wilting"].firstMatch
        XCTAssertTrue(wilting.waitForExistence(timeout: 5))
        wilting.tap()
        app.buttons["checkIn.save"].tap()
        XCTAssertTrue(app.staticTexts["Yellowing · Wilting"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["A few lower leaves look pale"].exists)

        let delete = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "story.checkIn.delete.")).firstMatch
        XCTAssertTrue(delete.waitForExistence(timeout: 5))
        delete.tap()
        // Tap the confirmation's own Delete button. The row's Delete button shares this
        // label and stays in the tree behind the popover, so an index into all matches
        // lands on the covered row button on iOS 26.
        app.popovers.buttons["Delete check-in"].firstMatch.tap()
        XCTAssertFalse(app.staticTexts["Plant check-in · observation"].waitForExistence(timeout: 2))
    }


    func testObservationCanBeRecordedFromToday() {
        let app = XCUIApplication()
        app.launchArguments = ["FEEDGOOD_UI_TESTING"]
        app.launch()
        app.tabBars.buttons["My Plants"].tap()
        app.buttons["plants.add"].tap()
        let name = app.textFields["plants.name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Today fern")
        app.buttons["plants.save"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["plants.row.Today fern"].waitForExistence(timeout: 5))

        app.tabBars.buttons["Today"].tap()
        let entry = app.buttons["today.observation"]
        XCTAssertTrue(entry.waitForExistence(timeout: 5))
        for _ in 0..<5 {
            if entry.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(entry.isHittable, "The observation entry should be visible before tapping.")
        entry.tap()

        // One active plant skips the plant choice and opens the shared editor.
        let yellowing = app.descendants(matching: .any)["checkIn.sign.yellowing"].firstMatch
        XCTAssertTrue(yellowing.waitForExistence(timeout: 5))
        yellowing.tap()
        app.buttons["checkIn.save"].tap()
        XCTAssertTrue(app.buttons["checkIn.save"].waitForNonExistence(timeout: 5), "The editor should dismiss after saving.")

        app.tabBars.buttons["My Plants"].tap()
        let row = app.descendants(matching: .any)["plants.row.Today fern"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        let journalButton = app.buttons["plantDetail.journal"]
        XCTAssertTrue(journalButton.waitForExistence(timeout: 5))
        for _ in 0..<5 {
            if journalButton.isHittable { break }
            app.swipeUp()
        }
        journalButton.tap()
        app.buttons["journal.story"].tap()
        XCTAssertTrue(app.staticTexts["Plant check-in · observation"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Yellowing"].exists)
    }
}
