import XCTest

final class SettingsTests: XCTestCase {
    /// A form opens over the settings, and the settings show its result. With the sample open no backup is made.
    // covers: FR-BAK-001
    @MainActor
    func testAFigureOpensItsFormAndComesBackChanged() {
        let app = XCUIApplication.withoutSystemLog()
        app.launchArguments = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-sample", "1", "-today", "2026-12-29", "-sheet", "ayarlar"]
        app.launch()
        let target = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Varlık başına hedef'")).firstMatch
        XCTAssertTrue(target.waitForExistence(timeout: 60))
        XCTAssertTrue(target.label.contains("100.000 lira"), target.label)
        target.tap()
        let field = app.textFields["Hedef (TL)"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.typeText("5")
        app.buttons["Kaydet"].tap()
        XCTAssertTrue(field.waitForNonExistence(timeout: 10))
        XCTAssertTrue(target.label.contains("1.000.005 lira"), target.label)

        let backup = app.buttons["Yedek al"]
        for _ in 0..<4 where !backup.isHittable { app.swipeUp() }
        XCTAssertTrue(backup.exists)
        XCTAssertFalse(backup.isEnabled)
    }

    /// The settings cover the bar of the tab below, so they have their own.
    // covers: FR-STO-004, FR-STO-005
    @MainActor
    func testAGoalRemovedInTheSettingsCanBeTakenBackThere() {
        let app = XCUIApplication.withoutSystemLog()
        app.launchArguments = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-sample", "1", "-today", "2026-12-29", "-sheet", "ayarlar"]
        app.launch()
        let goal = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Birikim hedefi'")).firstMatch
        XCTAssertTrue(goal.waitForExistence(timeout: 60))
        goal.tap()
        let remove = app.buttons["Hedefi kaldır"], bars = app.buttons.matching(identifier: "Geri al")
        XCTAssertTrue(app.navigationBars["Hedef"].waitForExistence(timeout: 10))
        for _ in 0..<4 where !(remove.exists && remove.isHittable) { app.swipeUp() }
        remove.tap()
        app.answer("Hedefi sil")
        XCTAssertTrue(bars.firstMatch.waitForExistence(timeout: 8))
        XCTAssertTrue(app.navigationBars["Hedef"].waitForNonExistence(timeout: 8))
        XCTAssertTrue(goal.label.contains("Yok"), goal.label)
        // The tab below may have its own bar, which nobody can tap now.
        guard let undo = bars.allElementsBoundByIndex.first(where: \.isHittable) else { return XCTFail("the bar lies under the settings") }
        undo.tap()
        XCTAssertTrue(bars.firstMatch.waitForNonExistence(timeout: 8))
        XCTAssertTrue(goal.label.contains("900.000 lira"), goal.label)
    }

    /// The policy can be read inside the app. Its page has no other picture.
    // covers: FR-SHP-001
    @MainActor
    func testThePrivacyPolicyIsInTheApp() {
        let app = XCUIApplication.withoutSystemLog()
        app.launchArguments = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-sample", "1", "-today", "2026-12-29", "-sheet", "ayarlar"]
        app.launch()
        let policy = app.buttons["Gizlilik politikası"]
        XCTAssertTrue(app.buttons["Bitti"].waitForExistence(timeout: 60))
        for _ in 0..<8 where !(policy.exists && policy.isHittable) { app.swipeUp() }
        policy.tap()
        XCTAssertTrue(app.staticTexts["Nerede durur"].waitForExistence(timeout: 10))
        let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        picture.name = "gizlilik-politikasi"
        picture.lifetime = .keepAlways
        add(picture)
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(policy.waitForExistence(timeout: 10))
    }
}
