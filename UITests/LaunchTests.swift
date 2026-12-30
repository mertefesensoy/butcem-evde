import XCTest

final class LaunchTests: XCTestCase {
    @MainActor
    func testTheAppOpensOnTheSummary() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30))
    }
}
