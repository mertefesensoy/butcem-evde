import XCTest

/// Hedef: adding money raises the lake, or fills a further goal's bowl. CI takes the pictures (scripts/ci/screens.sh).
final class GoalTests: XCTestCase {
    private let lake = Screen(name: "hedef", option: "-tab"), details = Screen(name: "ayrintilar", option: "-sheet")

    override func setUp() { continueAfterFailure = false }

    /// Like `XCUIApplication.open`, but things move: these tests see the drop fall and the sheet close.
    @MainActor
    private func open(_ screen: Screen, _ more: String...) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-sample", "1", "-today", "2026-12-29", screen.option, screen.name, "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR",
        ] + more
        app.launch()
        XCTAssertTrue(app.isReady(on: screen), "\(screen.name) was never ready")
        return app
    }

    @MainActor
    private func element(_ app: XCUIApplication, saying text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    /// Nothing taps the amount in these tests: typing fails when the field didn't take the keyboard by itself.
    // covers: FR-GOL-003, FR-LAK-004
    @MainActor
    func testAddingMoneyRaisesTheLake() {
        let app = open(lake)
        XCTAssertTrue(element(app, saying: "%43,9").waitForExistence(timeout: 30))
        app.buttons["Para ekle"].tap()
        let amount = app.textFields.firstMatch
        XCTAssertTrue(amount.waitForExistence(timeout: 30))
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
        let app = open(details)
        let add = app.buttons["Örnek tatil: para ekle"]
        for _ in 0..<6 where !(add.exists && add.isHittable) { app.swipeUp() }
        add.tap()
        let amount = app.textFields.firstMatch
        XCTAssertTrue(amount.waitForExistence(timeout: 30))
        amount.typeText("9000")
        app.buttons["Ekle"].tap()
        XCTAssertTrue(element(app, saying: "%50,0").waitForExistence(timeout: 30), "the percentage never changed")
    }

    // covers: FR-GOL-003
    @MainActor
    func testTwoQuickTapsAddTheMoneyOnce() {
        let app = open(lake)
        app.buttons["Para ekle"].tap()
        let amount = app.textFields.firstMatch
        XCTAssertTrue(amount.waitForExistence(timeout: 30))
        amount.typeText("5000")
        app.buttons["Ekle"].doubleTap()
        XCTAssertTrue(element(app, saying: "400.300").waitForExistence(timeout: 30), "it wasn't added exactly once")
    }

    /// The moment stands still before the landing, so the tap surely comes during it.
    // covers: FR-LAK-004
    @MainActor
    func testATapDuringTheMomentOnlyFinishesIt() {
        let app = open(lake, "-moment", "190")
        XCTAssertTrue(element(app, saying: "%43,9").waitForExistence(timeout: 30))
        app.buttons["Para ekle"].tap()
        XCTAssertTrue(element(app, saying: "%48,9").waitForExistence(timeout: 10), "the tap didn't finish the moment")
        XCTAssertFalse(app.textFields.firstMatch.waitForExistence(timeout: 3), "the button under the drop opened its sheet")
        app.buttons["Para ekle"].tap()
        XCTAssertTrue(app.textFields.firstMatch.waitForExistence(timeout: 30), "the button is dead after the moment")
    }

    // covers: FR-LAK-004
    @MainActor
    func testInTheListADragScrollsDuringTheMomentAndATapOnlyFinishesIt() {
        let app = open(details, "-moment", "190")
        let price = element(app, saying: "900.000"), add = app.buttons["Örnek tatil: para ekle"]
        XCTAssertTrue(price.waitForExistence(timeout: 30))
        let before = price.frame.minY
        app.swipeUp()
        XCTAssertTrue(!price.exists || price.frame.minY < before - 40, "the list didn't scroll")
        for _ in 0..<5 where !(add.exists && add.isHittable) { app.swipeUp() }
        XCTAssertTrue(element(app, saying: "%35,0").exists, "the drag finished the moment")
        add.tap()
        XCTAssertTrue(element(app, saying: "%40,0").waitForExistence(timeout: 10), "the tap didn't finish the moment")
        XCTAssertFalse(app.textFields.firstMatch.waitForExistence(timeout: 3), "the button under the drop opened its sheet")
    }

    /// The lake's height is its scale, so the bar "Örnek tatil silindi" must not change it.
    // covers: FR-LAK-001, FR-STO-004
    @MainActor
    func testTheUndoBarDoesNotMoveTheLake() throws {
        let app = open(lake)
        let button = app.buttons["Para ekle"], bar = app.buttons["Geri al"]
        XCTAssertTrue(button.waitForExistence(timeout: 30))
        let before = button.frame.minY
        app.buttons["Ayrıntılar"].tap()
        let goal = element(app, saying: "Örnek tatil,")
        for _ in 0..<6 where !(goal.exists && goal.isHittable) { app.swipeUp() }
        goal.swipeLeft()
        app.buttons["Sil"].firstMatch.tap()
        XCTAssertTrue(bar.waitForExistence(timeout: 5))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        let after = button.frame.minY
        // The bar goes after ten seconds, and a slow machine can need longer than that to get here.
        try XCTSkipUnless(bar.exists, "too slow: the bar is gone")
        XCTAssertEqual(after, before, accuracy: 1, "the lake changed its height")
        keep(app, "hedef-undo")
        app.swipeUp()
        let end = button.frame.maxY
        try XCTSkipUnless(bar.exists, "too slow: the bar is gone")
        XCTAssertLessThan(end, bar.frame.minY, "the bar still covers the button")
    }

    /// Pictures only: the mark where there is little air above the water. CI's strip shows it at 49%.
    // covers: FR-LAK-004
    @MainActor
    func testPicturesOfTheMarkInLittleAir() {
        keep(open(lake, "-moment", "560", "-filled", "95"), "moment-lake-95")
        for (filled, name) in [("0", "moment-bowl-40"), ("95", "moment-bowl-95")] {
            let app = open(details, "-moment", "560", "-filled", filled)
            let add = app.buttons["Örnek tatil: para ekle"]
            for _ in 0..<6 where !(add.exists && add.isHittable) { app.swipeUp() }
            keep(app, name)
        }
    }

    @MainActor
    private func keep(_ app: XCUIApplication, _ name: String) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}
