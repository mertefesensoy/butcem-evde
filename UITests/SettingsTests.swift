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
