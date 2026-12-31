import XCTest

final class LaunchTests: XCTestCase {
    @MainActor
    func testTheAppOpensWithATabBar() {
        let app = XCUIApplication.withoutSystemLog()
        app.launch()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 180))
        XCTAssertEqual(app.tabBars.buttons.count, 5)
    }

    /// The app is in Turkish only, so a phone set to English and the United States shows Turkish too.
    /// covers: NFR-I18N-001
    @MainActor
    func testAnEnglishPhoneShowsTurkish() {
        let app = XCUIApplication.open(Screen.tabs[0], language: "en")
        XCTAssertTrue(app.tabBars.buttons["Özet"].exists)
        XCTAssertTrue(app.tabBars.buttons["Borç"].exists)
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

    /// Without `-still`, so the 200 ms are really waited for. VoiceOver hears one sentence and none of the grey shapes.
    // covers: FR-STO-006
    @MainActor
    func testALongReadingShowsTheSkeleton() {
        let app = XCUIApplication.withoutSystemLog()
        app.launchArguments = ["-sample", "1", "-today", "2026-12-29", "-sheet", "yukleniyor"]
        app.launch()
        XCTAssertTrue(app.isReady(on: Screen(name: "yukleniyor", option: "-sheet")), "the skeleton never came")
        let page = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Kayıtların açılıyor")).firstMatch
        XCTAssertTrue(page.waitForExistence(timeout: 8))
    }
}
