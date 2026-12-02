import XCTest

/// PRD-027 Stage 2 (#114): activation journey paths that were not yet pinned
/// by a UI test: leaving Add Plant without saving, and the blank-name guard.
final class ActivationJourneyUITests: XCTestCase {
    private func launchToAddPlant() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["FEEDGOOD_UI_TESTING"]
        app.launch()
        app.tabBars.buttons["My Plants"].tap()
        app.buttons["plants.add"].tap()
        return app
    }

    func testCancellingAddPlantSavesNothingAndKeepsTheEmptyGarden() {
        let app = launchToAddPlant()
        let name = app.textFields["plants.name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Cancelled fern")
        app.buttons["Cancel"].tap()
        XCTAssertTrue(name.waitForNonExistence(timeout: 5))
        XCTAssertFalse(app.descendants(matching: .any)["plants.row.Cancelled fern"].exists)
        XCTAssertTrue(app.buttons["plants.add"].waitForExistence(timeout: 5))
    }

    func testSaveStaysDisabledUntilThePlantHasAName() {
        let app = launchToAddPlant()
        let name = app.textFields["plants.name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        let save = app.buttons["plants.save"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        XCTAssertFalse(save.isEnabled)
        name.tap()
        name.typeText("   ")
        XCTAssertFalse(save.isEnabled)
        name.typeText("Named fern")
        let enabled = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isEnabled == true"), object: save)
        XCTAssertEqual(XCTWaiter().wait(for: [enabled], timeout: 5), .completed)
    }
}
