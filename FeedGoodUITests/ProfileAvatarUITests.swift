import XCTest

final class ProfileAvatarUITests: XCTestCase {
    private func launch(_ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["FEEDGOOD_UI_TESTING"] + extra
        app.launch()
        return app
    }

    private func openProfile(_ app: XCUIApplication) {
        let button = app.buttons["profile.open"]
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        button.tap()
        XCTAssertTrue(app.navigationBars["Profile"].waitForExistence(timeout: 5))
    }

    private func capture(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "SIMULATOR - Profile avatar - \(name)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testDefaultStateShowsMenuWithoutAvatarOrRemove() {
        let app = launch()
        openProfile(app)
        let menu = app.buttons["profile.avatar.menu"]
        XCTAssertTrue(menu.waitForExistence(timeout: 5))
        XCTAssertFalse(app.images["profile.avatar.image"].exists)
        menu.tap()
        // Photos selection needs no permission and is always offered.
        XCTAssertTrue(app.buttons["profile.avatar.choosePhotos"].waitForExistence(timeout: 5))
        // The simulator has no camera: the capture action hides rather than failing.
        XCTAssertFalse(app.buttons["profile.avatar.takePhoto"].exists)
        // Nothing saved: nothing to remove.
        XCTAssertFalse(app.buttons["profile.avatar.remove"].exists)
        capture(app, "default state")
    }

    func testSavedAvatarShowsAndRemoveRestoresDefault() {
        let app = launch(["FEEDGOOD_SEED_AVATAR"])
        openProfile(app)
        XCTAssertTrue(app.images["profile.avatar.image"].waitForExistence(timeout: 5))
        capture(app, "saved avatar")
        let menu = app.buttons["profile.avatar.menu"]
        XCTAssertTrue(menu.waitForExistence(timeout: 5))
        menu.tap()
        let remove = app.buttons["profile.avatar.remove"]
        XCTAssertTrue(remove.waitForExistence(timeout: 5))
        remove.tap()
        // Removal is gated behind a confirmation; cancel keeps the picture.
        let cancel = app.buttons["profile.avatar.remove.cancel"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 5))
        cancel.tap()
        XCTAssertTrue(app.images["profile.avatar.image"].exists)
        menu.tap()
        app.buttons["profile.avatar.remove"].tap()
        let confirm = app.buttons["profile.avatar.remove.confirm"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        XCTAssertTrue(app.images["profile.avatar.image"].waitForNonExistence(timeout: 5))
        // The default returns and the menu stays usable.
        XCTAssertTrue(app.buttons["profile.avatar.menu"].waitForExistence(timeout: 5))
        capture(app, "after remove")
    }
}
