import XCTest

/// "Eldeki para" on Özet: writing it, choosing how it starts, and the way from an investment record to its asset.
final class CashTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    private func open(_ option: String, _ name: String) -> XCUIApplication {
        let app = XCUIApplication.withoutSystemLog()
        app.launchArguments = ["-sample", "1", "-today", "2026-12-29", option, name, "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"]
        app.launch()
        XCTAssertTrue(app.isReady(on: Screen(name: name, option: option)), "\(name) was never ready")
        return app
    }

    @MainActor
    private func element(_ app: XCUIApplication, saying text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    @MainActor
    private func button(_ app: XCUIApplication, saying text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    /// The sample has 15.000 in hand and a net worth of 214.400.
    // covers: FR-CSH-002, FR-SUM-001
    @MainActor
    func testTheAnswerBecomesTheFigure() {
        let app = open("-tab", "ozet")
        XCTAssertTrue(element(app, saying: "Net varlık, 214.400 lira").waitForExistence(timeout: 30))
        button(app, saying: "Eldeki para, 15.000 lira").tap()
        let amount = app.textFields["Tutar"]
        XCTAssertTrue(amount.waitForExistence(timeout: 30))
        amount.typeText("98000")
        app.buttons["Kaydet"].tap()
        XCTAssertTrue(element(app, saying: "Net varlık, 297.400 lira").waitForExistence(timeout: 30))
        XCTAssertTrue(button(app, saying: "Eldeki para, 98.000 lira").exists)
    }

    /// Without an opening amount net worth is what it was before there was such a figure.
    // covers: FR-CSH-003
    @MainActor
    func testRecordsFromBeforeAreAskedAbout() {
        let app = open("-sheet", "eldeki-para-sor")
        XCTAssertTrue(element(app, saying: "Net varlık, 199.400 lira").waitForExistence(timeout: 30))
        XCTAssertTrue(app.buttons["Elindeki tutarı yaz"].exists)
        button(app, saying: "Kayıtlarından hesapla, 218.060 lira").tap()
        XCTAssertTrue(element(app, saying: "Net varlık, 417.460 lira").waitForExistence(timeout: 30))
        XCTAssertTrue(button(app, saying: "Eldeki para, 218.060 lira").exists)
        XCTAssertFalse(button(app, saying: "Kayıtlarından hesapla").exists, "it still asks")
    }

    /// 269.500 owned, 70.100 of debt and 12.400 more spent than there was. The water is still net worth.
    // covers: FR-CSH-004, FR-LAK-002
    @MainActor
    func testBelowZeroIsSaidAndCanBeCorrected() {
        let app = open("-sheet", "eldeki-para-eksi")
        let card = "Net varlık, 187.000 lira. Eldeki para, -12.400 lira. Kalan borç, 70.100 lira. Sahip olduklarının toplamı 269.500 lira. Su seviyesi %69,4."
        XCTAssertTrue(element(app, saying: card).waitForExistence(timeout: 30))
        XCTAssertTrue(element(app, saying: "Elinde olandan fazlası çıkmış görünüyor").exists)
        app.buttons["Elindeki tutarı yaz"].firstMatch.tap()
        let amount = app.textFields["Tutar"]
        XCTAssertTrue(amount.waitForExistence(timeout: 30))
        amount.typeText("0")
        app.buttons["Kaydet"].tap()
        XCTAssertTrue(element(app, saying: "Net varlık, 199.400 lira. Kalan borç, 70.100 lira.").waitForExistence(timeout: 30))
        XCTAssertFalse(element(app, saying: "Elinde olandan fazlası çıkmış görünüyor").exists)
    }

    /// Long after the bar is gone, what was put aside goes back to the hand, and net worth never moves.
    // covers: FR-CSH-006, FR-GOL-003
    @MainActor
    func testGoalMoneyGoesBackToTheHand() {
        let app = open("-tab", "hedef"), amount = app.textFields.firstMatch
        app.buttons["Para ekle"].tap()
        XCTAssertTrue(amount.waitForExistence(timeout: 30))
        amount.typeText("5000")
        app.buttons["Ekle"].tap()
        XCTAssertTrue(element(app, saying: "400.300").waitForExistence(timeout: 30))
        app.tabBars.buttons["Özet"].tap()
        XCTAssertTrue(element(app, saying: "Net varlık, 214.400 lira").waitForExistence(timeout: 30))
        XCTAssertTrue(button(app, saying: "Eldeki para, 10.000 lira").exists)
        app.tabBars.buttons["Hedef"].tap()
        app.buttons["Ayrıntılar"].tap()
        let row = button(app, saying: "Birikim, 5.000 lira")
        XCTAssertTrue(app.navigationBars["Ayrıntılar"].waitForExistence(timeout: 30))
        for _ in 0..<6 where !(row.exists && row.isHittable) { app.swipeUp() }
        row.swipeLeft()
        app.buttons["Sil"].firstMatch.tap()
        XCTAssertTrue(element(app, saying: "5.000 TL hedef hesabından çıkar.").waitForExistence(timeout: 8))
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = "birikim-silme-sorusu"
        picture.lifetime = .keepAlways
        add(picture)
        app.answer("Eldeki paraya ekle ve sil")
        XCTAssertTrue(row.waitForNonExistence(timeout: 10))
        app.tabBars.buttons["Özet"].tap()
        XCTAssertTrue(button(app, saying: "Eldeki para, 15.000 lira").waitForExistence(timeout: 30))
        XCTAssertTrue(element(app, saying: "Net varlık, 214.400 lira").exists)
    }

    // covers: FR-CSH-005
    @MainActor
    func testAnInvestmentRecordLeadsToItsAsset() {
        let app = open("-sheet", "yeni-kayit")
        let amount = app.textFields["Tutar"]
        XCTAssertTrue(amount.waitForExistence(timeout: 30))
        amount.typeText("10000")
        app.segmentedControls.buttons["Yatırım"].tap()
        app.buttons["Altın alımı"].firstMatch.tap()
        app.buttons["Kaydet"].tap()
        XCTAssertTrue(element(app, saying: "10.000 lira eldeki parandan çıktı").waitForExistence(timeout: 30))
        app.buttons["Varlık ekle"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Yeni varlık"].waitForExistence(timeout: 30))
        XCTAssertTrue(element(app, saying: "Altın").exists, "the form starts with what was bought")
    }
}
