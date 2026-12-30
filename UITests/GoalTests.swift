import XCTest

/// Hedef: adding money raises the lake, and the frames of the moment as pictures.
final class GoalTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    /// Opens the app on a screen (App/Debug/LaunchOptions.swift) and waits until that very screen is up: the
    /// tab behind a sheet says that it's ready too.
    @MainActor
    private func open(_ option: String, _ name: String, _ more: [String] = [], still: Bool = true) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-sample", "1", "-today", "2026-12-29", "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"]
        app.launchArguments += still ? ["-still", "1"] : []
        app.launchArguments += [option, name] + more
        app.launch()
        let isUp = app.descendants(matching: .any).matching(identifier: "ready").matching(NSPredicate(format: "label == %@", name)).firstMatch
        // The first start after a boot can take minutes on CI.
        XCTAssertTrue(isUp.waitForExistence(timeout: 240), "\(name) was never ready")
        return app
    }

    @MainActor
    private func element(_ app: XCUIApplication, saying text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    // covers: FR-GOL-003, FR-LAK-004
    @MainActor
    func testAddingMoneyRaisesTheLake() {
        let app = open("-tab", "hedef", still: false)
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
        let app = open("-sheet", "para-ekle")
        XCTAssertTrue(app.textFields.firstMatch.waitForExistence(timeout: 30))
        app.buttons["Ekle"].tap()
        XCTAssertTrue(app.staticTexts["Bu alan boş."].waitForExistence(timeout: 10))
    }

    // covers: FR-GOL-004, FR-LAK-004
    @MainActor
    func testAddingMoneyToAFurtherGoalFillsItsBowl() {
        let app = open("-sheet", "ayrintilar", still: false)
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

    /// Not a check but evidence: the frames of the moment, and Hedef's pages in dark and at the largest text.
    // covers: FR-LAK-004, FR-LAK-001
    @MainActor
    func testPicturesOfTheMoment() {
        func picture(_ title: String, _ option: String, _ name: String, _ more: [String] = []) {
            let app = open(option, name, more)
            let shot = XCTAttachment(screenshot: app.screenshot())
            shot.name = title
            shot.lifetime = .keepAlways
            add(shot)
        }
        for time in [0, 190, 380, 560, 900, 980] {
            picture("moment-\(time)", "-tab", "hedef", ["-moment", "\(time)"])
        }
        let largest = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        let pages = [("-tab", "hedef"), ("-sheet", "para-ekle"), ("-sheet", "ayrintilar")]
        for (option, name) in pages {
            picture(name, option, name)
            picture(name + "-xxl", option, name, largest)
        }
        XCUIDevice.shared.appearance = .dark
        defer { XCUIDevice.shared.appearance = .light }
        for (option, name) in pages { picture(name + "-dark", option, name) }
    }
}
