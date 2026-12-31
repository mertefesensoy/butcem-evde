import XCTest

/// Covers FR-AST-001, FR-AST-005, FR-DBT-001 and FR-DBT-002 as a person meets them, on the sample ledger of
/// 29 December 2026.
final class InvestingTests: XCTestCase {
    @MainActor
    private func open(tab: String) -> XCUIApplication {
        let app = XCUIApplication.withoutSystemLog()
        app.launchArguments = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-sample", "1", "-today", "2026-12-29", "-tab", tab]
        app.launch()
        return app
    }

    @MainActor
    private func text(_ part: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", part)).firstMatch
    }

    @MainActor
    func testAnAssetOpensToItsFigures() {
        let app = open(tab: "yatirim")
        XCTAssertTrue(text("Portföy, 188.200 lira", in: app).waitForExistence(timeout: 30))
        XCTAssertTrue(text("+25.100 lira", in: app).exists)
        // The list draws a row only when it is near: scroll to it, as a person does.
        let stock = text("Örnek Hisse A", in: app)
        for _ in 0..<4 where !(stock.exists && stock.isHittable) { app.swipeUp() }
        XCTAssertTrue(stock.isHittable, "the first asset can be reached by scrolling")
        stock.tap()
        // It opens under the finger, just above the tab bar, so its later rows may still be off the screen.
        let cost = text("Ortalama maliyet", in: app)
        for _ in 0..<3 where !cost.waitForExistence(timeout: 3) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(cost.exists, "the asset opened, but its figures never came")
        let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        picture.name = "varlik-acik"
        picture.lifetime = .keepAlways
        add(picture)
    }

    @MainActor
    func testAPlanSaysHowMuchIsPaid() {
        let app = open(tab: "borc")
        XCTAssertTrue(text("Kalan borç, 70.100 lira", in: app).waitForExistence(timeout: 30))
        let phone = text("Telefon taksiti, 12.000,00 lira, 9 taksitin 4 tanesi ödendi", in: app)
        XCTAssertTrue(phone.waitForExistence(timeout: 10))
        phone.tap()
        XCTAssertTrue(text("10 Ocak 2027", in: app).waitForExistence(timeout: 10))
    }

    /// Around the `NavigationStack` the bar's inset didn't reach the list, and the last lines stayed under the bar.
    // covers: FR-STO-004
    @MainActor
    func testTheListScrollsClearOfTheUndoBar() throws {
        let app = open(tab: "borc")
        let plan = text("Telefon taksiti", in: app), bar = app.buttons["Geri al"]
        XCTAssertTrue(plan.waitForExistence(timeout: 30))
        plan.swipeLeft()
        app.buttons["Sil"].firstMatch.tap()
        app.answer("Borcu sil")
        XCTAssertTrue(bar.waitForExistence(timeout: 5))
        for _ in 0..<3 { app.swipeUp(velocity: .fast) }
        let last = text("Bu taksitleri ayrıca gider olarak girme", in: app)
        XCTAssertTrue(last.waitForExistence(timeout: 2))
        let end = last.frame.maxY
        // The bar goes after ten seconds, and a slow machine can need longer than that to get here.
        try XCTSkipUnless(bar.exists, "too slow: the bar is gone")
        XCTAssertLessThan(end, bar.frame.minY, "the bar covers the end of the list")
    }
}
