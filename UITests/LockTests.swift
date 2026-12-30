import XCTest

final class LockTests: XCTestCase {
    /// With the lock on, the app's content isn't there until the owner is. A simulator without a passcode opens.
    // covers: FR-SEC-002
    @MainActor
    func testNothingIsBehindTheLock() {
        let app = XCUIApplication.withoutSystemLog()
        app.launchArguments = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-sample", "1", "-today", "2026-12-29", "-lock", "1"]
        app.launch()
        // Either page needs a moment, and a phone without a passcode shows the first one only in passing.
        let isOpen = app.tabBars.firstMatch.waitForExistence(timeout: 15)
        let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        picture.name = "kilit"
        picture.lifetime = .keepAlways
        add(picture)
        XCTAssertNotEqual(isOpen, app.buttons["Kilidi aç"].exists)
    }
}
