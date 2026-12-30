import XCTest

/// Covers FR-AST-001, FR-AST-005, FR-DBT-001 and FR-DBT-002 as a person meets them, on the sample ledger of
/// 29 December 2026.
final class InvestingTests: XCTestCase {
    @MainActor
    private func open(tab: String) -> XCUIApplication {
        let app = XCUIApplication()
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
}
