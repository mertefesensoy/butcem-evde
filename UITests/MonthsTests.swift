import XCTest

/// Covers FR-TRX-002, FR-TRX-003 and FR-SUM-001 as a person meets them, on the sample ledger of 29 December 2026.
final class MonthsTests: XCTestCase {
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

    /// Asks only the buttons. XCTest writes a line to the log for every element it compares, and when nobody reads the log
    /// fast enough, a search through the whole page waits for it until it times out (run 52702595350: the app's main
    /// thread stood in `writev`, called by XCTest).
    @MainActor
    private func button(_ part: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", part)).firstMatch
    }

    /// A month opens, a category opens, and its record is there with kuruş.
    @MainActor
    func testAMonthOpensToItsRecords() {
        let app = open(tab: "aylar")
        let december = button("+30.940 lira", in: app)
        XCTAssertTrue(december.waitForExistence(timeout: 30))
        december.tap()
        XCTAssertTrue(app.navigationBars["Aralık 2026"].waitForExistence(timeout: 10))
        XCTAssertTrue(text("%36,6", in: app).exists)
        let rent = button("Kira, 23.400 lira", in: app)
        XCTAssertTrue(rent.waitForExistence(timeout: 10))
        rent.tap()
        XCTAssertTrue(button("23.400,00 lira", in: app).waitForExistence(timeout: 10))
    }

    /// A person looks for a payment, narrows it down and opens it (FR-TRX-007).
    @MainActor
    func testSearchingTheRecords() {
        let app = open(tab: "aylar")
        XCTAssertTrue(button("+30.940 lira", in: app).waitForExistence(timeout: 30))
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("market ")
        XCTAssertTrue(button("11.700,00 lira", in: app).waitForExistence(timeout: 15))
        XCTAssertFalse(button("+30.940 lira", in: app).exists, "the months are still there")
        field.typeText("kasım")
        XCTAssertTrue(button("11.700,00 lira", in: app).waitForNonExistence(timeout: 15), "December's is still there")
        XCTAssertTrue(button("10.296,00 lira", in: app).exists)
        let november = button("12.672,00 lira", in: app)
        XCTAssertTrue(november.exists)
        november.tap()
        XCTAssertTrue(app.buttons["Vazgeç"].waitForExistence(timeout: 10), "the record didn't open")
        app.buttons["Vazgeç"].tap()
        XCTAssertTrue(november.waitForExistence(timeout: 10))
        field.tap()
        field.typeText(" zzz")
        XCTAssertTrue(text("ile eşleşen kayıt yok", in: app).waitForExistence(timeout: 15))
    }

    /// The lake card is one sentence with every number in it.
    @MainActor
    func testTheLakeCardSaysItsNumbers() {
        let app = open(tab: "ozet")
        let card = text("Net varlık, 214.400 lira. Kalan borç, 70.100 lira. Sahip olduklarının toplamı 284.500 lira. Su seviyesi %75,4.", in: app)
        XCTAssertTrue(card.waitForExistence(timeout: 30))
        // An element of its own, for Voice Control.
        XCTAssertTrue(app.buttons["Kopyala, Net varlık"].firstMatch.isHittable)
    }
}
