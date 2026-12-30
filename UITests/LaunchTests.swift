import XCTest

final class LaunchTests: XCTestCase {
    @MainActor
    func testTheAppOpensWithATabBar() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 180))
        XCTAssertEqual(app.tabBars.buttons.count, 5)
    }

    @MainActor
    func testEveryTabOpensFromTheTabBar() throws {
        let built = try Screen.built().filter { $0.option == "-tab" }
        try XCTSkipIf(built.count < Screen.tabs.count, "only \(built.count) tabs call .ready() yet")
        let app = XCUIApplication.open(Screen.tabs[0])
        for (position, tab) in Screen.tabs.enumerated().reversed() {
            app.tabBars.buttons.element(boundBy: position).tap()
            XCTAssertTrue(app.isReady(on: tab, timeout: 60), "\(tab.name) didn't open")
        }
    }
}
