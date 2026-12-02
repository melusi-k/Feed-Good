import XCTest

/// PRD-028 Stage 3 (#131): deterministic automated accessibility checks in the
/// required ios-validation lane. Scope, selected audit types and the manual
/// procedures that complement them are documented in
/// docs/ACCESSIBILITY_TESTING.md. A failure here is a real finding: fix it or
/// file it with severity; never suppress it to keep the lane green.
final class AccessibilityAuditUITests: XCTestCase {
    /// The deterministic subset documented in docs/ACCESSIBILITY_TESTING.md:
    /// readable text descriptions, no clipped text, minimum hit regions.
    /// Dynamic Type and contrast stay on the documented manual route.
    private let auditTypes: XCUIAccessibilityAuditType = [
        .sufficientElementDescription,
        .textClipped,
        .hitRegion,
    ]

    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["FEEDGOOD_UI_TESTING"]
        app.launch()
        return app
    }

    func testTodayDefaultStatePassesSelectedAccessibilityAudits() throws {
        let app = launch()
        XCTAssertTrue(app.tabBars.buttons["Today"].waitForExistence(timeout: 5))
        try app.performAccessibilityAudit(for: auditTypes)
    }

    func testProfileDefaultStatePassesSelectedAccessibilityAudits() throws {
        let app = launch()
        let button = app.buttons["profile.open"]
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        button.tap()
        XCTAssertTrue(app.navigationBars["Profile"].waitForExistence(timeout: 5))
        try app.performAccessibilityAudit(for: auditTypes)
    }
}
