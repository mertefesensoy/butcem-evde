import XCTest

final class FormsTests: XCTestCase {
    @MainActor
    private func open(_ sheet: String, _ more: String...) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-sample", "1", "-today", "2026-12-29", "-sheet", sheet] + more
        app.launch()
        return app
    }

    /// A field for names. It can grow, and iOS then calls it a text view.
    @MainActor
    private func text(_ name: String, in app: XCUIApplication) -> XCUIElement { app.descendants(matching: .any)[name].firstMatch }

    @MainActor
    private func keepPicture(_ name: String) {
        let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }

    /// The keypad is up, the understood value is spoken, and a chip and "Kaydet" are all it takes.
    // covers: FR-TRX-006, FR-NUM-003
    @MainActor
    func testANewRecordTakesTwoTapsAfterTheDigits() {
        let app = open("yeni-kayit")
        let amount = app.textFields["Tutar"]
        XCTAssertTrue(amount.waitForExistence(timeout: 60))
        // Typing fails here when the field didn't take the keyboard by itself.
        amount.typeText("1250,5")
        XCTAssertEqual(amount.value as? String, "1250,5, okunan 1.250,5 lira")
        keepPicture("yeni-kayit")
        app.buttons["Market"].tap()
        XCTAssertTrue(app.buttons["Market"].isSelected)
        app.buttons["Kaydet"].tap()
        XCTAssertTrue(amount.waitForNonExistence(timeout: 10))
    }

    /// A refused form stays open, says why, and says it at the field.
    // covers: FR-TRX-006
    @MainActor
    func testAMissingCategoryIsSaidUnderTheChips() {
        let app = open("yeni-kayit")
        let amount = app.textFields["Tutar"]
        XCTAssertTrue(amount.waitForExistence(timeout: 60))
        app.buttons["Kaydet"].tap()
        XCTAssertTrue(app.staticTexts["Bu alan boş."].waitForExistence(timeout: 5))
        amount.typeText("5")
        XCTAssertFalse(app.staticTexts["Bu alan boş."].exists)
        app.buttons["Kaydet"].tap()
        XCTAssertTrue(app.staticTexts["Bir kategori seç."].waitForExistence(timeout: 5))
        keepPicture("yeni-kayit-kategori-yok")
    }

    /// A word that is in no list is one tap away from being a category.
    // covers: FR-TRX-005
    @MainActor
    func testASearchedWordCanBecomeACategory() {
        let app = open("kategoriler")
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 60))
        search.tap()
        search.typeText("Bahar")
        let add = app.buttons["“Bahar” ekle"]
        XCTAssertTrue(add.waitForExistence(timeout: 10))
        keepPicture("kategoriler-arama")
        add.tap()
        let chip = app.buttons["Bahar"]
        XCTAssertTrue(chip.waitForExistence(timeout: 10))
        XCTAssertTrue(chip.isSelected)
    }

    @MainActor
    func testPicturesInTheDarkAndAtTheLargestText() {
        XCUIDevice.shared.appearance = .dark
        defer { XCUIDevice.shared.appearance = .light }
        let app = open("yeni-kayit", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL")
        XCTAssertTrue(app.textFields["Tutar"].waitForExistence(timeout: 60))
        app.textFields["Tutar"].typeText("2400")
        keepPicture("yeni-kayit-dark-ax5")
        let normal = open("yeni-kayit")
        XCTAssertTrue(normal.textFields["Tutar"].waitForExistence(timeout: 60))
        normal.buttons["Kira"].tap()
        keepPicture("yeni-kayit-dark")
    }

    /// The last number of a long form, at the largest text: the keyboard must not cover it.
    // covers: FR-NUM-003
    @MainActor
    func testTheKeyboardLeavesTheFieldInSight() {
        let app = open("varlik", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL")
        let field = app.textFields["Alınan temettü"]
        XCTAssertTrue(text("Ad veya kod", in: app).waitForExistence(timeout: 60))
        for _ in 0..<8 where !(field.exists && field.isHittable) { app.swipeUp(velocity: .slow) }
        field.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 10))
        field.typeText("1")
        keepPicture("varlik-klavye-ax5")
        XCTAssertLessThanOrEqual(field.frame.maxY, app.keyboards.firstMatch.frame.minY)
    }

    /// The number pad has no key that goes on, so the bar above it does.
    // covers: FR-AST-002
    @MainActor
    func testTheArrowsLeadThroughAForm() {
        let app = open("yeni-varlik")
        let name = text("Ad veya kod", in: app)
        XCTAssertTrue(name.waitForExistence(timeout: 60))
        name.typeText("ABC")
        XCTAssertFalse(app.buttons["Önceki"].isEnabled)
        app.buttons["Sonraki"].tap()
        // Typing fails here when the field didn't take the keyboard.
        app.textFields["Adet"].typeText("3")
        keepPicture("yeni-varlik-oklar")
        app.buttons["Bitti"].tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5))
    }

    /// Nothing that was typed goes without a question, and the sheet still opens and closes as before.
    // covers: FR-TRX-006
    @MainActor
    func testPullingDownAChangedFormAsks() {
        let app = open("yeni-varlik")
        let name = text("Ad veya kod", in: app), add = app.buttons["Varlık ekle"].firstMatch
        func pullDown() {
            let bar = app.navigationBars["Yeni varlık"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            bar.press(forDuration: 0.1, thenDragTo: bar.withOffset(CGVector(dx: 0, dy: 600)))
        }
        XCTAssertTrue(name.waitForExistence(timeout: 60))
        pullDown()
        XCTAssertTrue(name.waitForNonExistence(timeout: 10), "nothing was typed, so nothing is asked")
        add.tap()
        XCTAssertTrue(name.waitForExistence(timeout: 10))
        name.typeText("ABC")
        pullDown()
        let discard = app.buttons["Yazdıklarımı sil"]
        XCTAssertTrue(discard.waitForExistence(timeout: 10))
        XCTAssertTrue(name.exists)
        keepPicture("yeni-varlik-vazgec")
        discard.tap()
        XCTAssertTrue(name.waitForNonExistence(timeout: 10))
        add.tap()
        XCTAssertTrue(name.waitForExistence(timeout: 10))
        XCTAssertNotEqual(name.value as? String, "ABC")
    }

    /// Deleting asks nothing, and the bar brings the record back.
    // covers: FR-STO-004
    @MainActor
    func testADeletedRecordCanBeBroughtBack() {
        let app = open("kayit")
        XCTAssertTrue(app.textFields["Tutar"].waitForExistence(timeout: 60))
        let delete = app.buttons["Sil"]
        for _ in 0..<4 where !delete.isHittable { app.swipeUp() }
        delete.tap()
        let bar = app.staticTexts["Ulaşım ve araç kaydı silindi"]
        XCTAssertTrue(bar.waitForExistence(timeout: 8))
        keepPicture("geri-al")
        app.buttons["Geri al"].tap()
        XCTAssertTrue(bar.waitForNonExistence(timeout: 5))
    }
}
