import XCTest

/// Hedef: adding money raises the lake, or fills a further goal's bowl. CI takes the pictures (scripts/ci/screens.sh).
final class GoalTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    /// Like `XCUIApplication.open`, but things move: these tests see the drop fall and the sheet close.
    @MainActor
    private func open(_ screen: Screen) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-sample", "1", "-today", "2026-12-29", screen.option, screen.name, "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR",
        ]
        app.launch()
        XCTAssertTrue(app.isReady(on: screen), "\(screen.name) was never ready")
        return app
    }

    @MainActor
    private func element(_ app: XCUIApplication, saying text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    // covers: FR-GOL-003, FR-LAK-004
    @MainActor
    func testAddingMoneyRaisesTheLake() {
        let app = open(Screen(name: "hedef", option: "-tab"))
        XCTAssertTrue(element(app, saying: "%43,9").waitForExistence(timeout: 30))
        app.buttons["Para ekle"].tap()
        let amount = app.textFields.firstMatch
        XCTAssertTrue(amount.waitForExistence(timeout: 30))
        amount.tap()
        amount.typeText("5000")
        app.buttons["Ekle"].tap()
        XCTAssertTrue(element(app, saying: "%44,5").waitForExistence(timeout: 30), "the percentage never changed")
        XCTAssertTrue(element(app, saying: "400.300").exists)
    }

    // covers: FR-GOL-003
    @MainActor
    func testAnEmptyAmountIsNotAdded() {
        let app = open(Screen(name: "para-ekle", option: "-sheet"))
        XCTAssertTrue(app.textFields.firstMatch.waitForExistence(timeout: 30))
        app.buttons["Ekle"].tap()
        XCTAssertTrue(app.staticTexts["Bu alan boş."].waitForExistence(timeout: 10))
    }

    // covers: FR-GOL-004, FR-LAK-004
    @MainActor
    func testAddingMoneyToAFurtherGoalFillsItsBowl() {
        let app = open(Screen(name: "ayrintilar", option: "-sheet"))
        let add = app.buttons["Örnek tatil: para ekle"]
        for _ in 0..<6 where !(add.exists && add.isHittable) { app.swipeUp() }
        add.tap()
        let amount = app.textFields.firstMatch
        XCTAssertTrue(amount.waitForExistence(timeout: 30))
        amount.tap()
        amount.typeText("9000")
        app.buttons["Ekle"].tap()
        XCTAssertTrue(element(app, saying: "%50,0").waitForExistence(timeout: 30), "the percentage never changed")
    }
}
