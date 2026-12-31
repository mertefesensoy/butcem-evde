import XCTest

final class FormsTests: XCTestCase {
    @MainActor
    private func open(_ sheet: String, _ more: String...) -> XCUIApplication {
        let app = XCUIApplication.withoutSystemLog()
        app.launchArguments = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-sample", "1", "-today", "2026-12-29", "-sheet", sheet] + more
        app.launch()
        return app
    }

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

    /// The amount and the kind leave room for the first two categories, also when every text is at its largest.
    // covers: FR-TRX-005, NFR-A11Y-002
    @MainActor
    func testTwoCategoriesStandAboveTheKeypadAtTheLargestText() {
        let app = open("yeni-kayit", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL")
        let keypad = app.keyboards.firstMatch
        XCTAssertTrue(keypad.waitForExistence(timeout: 60))
        keepPicture("yeni-kayit-en-buyuk")
        for name in ["Elektrik", "Diğer"] {
            let category = app.buttons[name].firstMatch
            XCTAssertTrue(category.waitForExistence(timeout: 10), name)
            XCTAssertLessThanOrEqual(category.frame.maxY, keypad.frame.minY, "\(name) lies under the keypad")
        }
    }

    /// A refused form stays open, says why, and says it at the field.
    // covers: FR-TRX-006
    @MainActor
    func testAMissingCategoryIsSaidUnderTheChips() {
        let app = open("yeni-kayit")
        let amount = app.textFields["Tutar"]
        XCTAssertTrue(amount.waitForExistence(timeout: 60))
        app.buttons["Kaydet"].tap()
        XCTAssertTrue(app.staticTexts["Bir sayı yaz."].waitForExistence(timeout: 5))
        amount.typeText("5")
        XCTAssertFalse(app.staticTexts["Bir sayı yaz."].exists)
        app.buttons["Kaydet"].tap()
        XCTAssertTrue(app.staticTexts["Bir kategori seç."].waitForExistence(timeout: 5))
        keepPicture("yeni-kayit-kategori-yok")
    }

    @MainActor
    func testThePageAtTheLargestText() {
        let app = open("yeni-kayit", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL")
        XCTAssertTrue(app.textFields["Tutar"].waitForExistence(timeout: 60))
        app.textFields["Tutar"].typeText("2400")
        // Dark mode is in the pictures job: a test can't switch it, the app stays light.
        keepPicture("yeni-kayit-ax5")
    }

    /// The last number of a long form, at the largest text: the keyboard must not cover it.
    // covers: FR-NUM-003
    @MainActor
    func testTheKeyboardLeavesTheFieldInSight() {
        let app = open("varlik", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL")
        let field = app.textFields["Alınan temettü"]
        XCTAssertTrue(app.textFields["Ad veya kod"].waitForExistence(timeout: 60))
        for _ in 0..<8 where !(field.exists && field.isHittable) { app.swipeUp(velocity: .slow) }
        field.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 10))
        field.typeText("1")
        keepPicture("varlik-klavye-ax5")
        // The bar stands on the keyboard.
        XCTAssertLessThanOrEqual(field.frame.maxY, app.buttons["Bitti"].firstMatch.frame.minY)
    }

    /// The number pad has no key that goes on, so the bar above it does.
    // covers: FR-DBT-001
    @MainActor
    func testTheArrowsLeadThroughAForm() {
        let app = open("yeni-borc")
        let name = app.textFields["Ad"]
        XCTAssertTrue(name.waitForExistence(timeout: 60))
        name.typeText("ABC")
        XCTAssertFalse(app.buttons["Önceki"].isEnabled)
        app.buttons["Sonraki"].tap()
        // Typing fails here when the field didn't take the keyboard.
        app.textFields["Aylık taksit (TL)"].typeText("3")
        keepPicture("yeni-borc-oklar")
        app.buttons["Bitti"].tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5))
    }

    /// A form of numbers opens on the pad, which has no way on and none out. On iOS 26 the pictures show the same.
    // covers: FR-AST-004, NFR-A11Y-002
    @MainActor
    func testTheNumberPadHasAWayOnAndOut() {
        let app = open("alim"), pad = app.keyboards.firstMatch, done = app.buttons["Bitti"].firstMatch
        XCTAssertTrue(pad.waitForExistence(timeout: 60))
        XCTAssertTrue(done.waitForExistence(timeout: 5) && done.isHittable)
        XCTAssertLessThanOrEqual(done.frame.maxY, pad.frame.minY + 1)
        XCTAssertEqual(app.textFields["Alış kuru (TL)"].value as? String, "İsteğe bağlı")
        keepPicture("alim-klavye")
        done.tap()
        XCTAssertTrue(pad.waitForNonExistence(timeout: 5))
    }

    /// Yeni kayıt has no bar over the pad. A tap beside the chips closes it, and so does a category after the amount.
    // covers: FR-TRX-006
    @MainActor
    func testThePadOfANewRecordCloses() {
        let app = open("yeni-kayit"), pad = app.keyboards.firstMatch, amount = app.textFields["Tutar"]
        XCTAssertTrue(pad.waitForExistence(timeout: 60))
        app.buttons["Elektrik"].firstMatch.tap()
        XCTAssertFalse(pad.waitForNonExistence(timeout: 2), "the amount is still missing")
        // At the end of the first row. 16 points beside a chip is still the chip: there "Tüm kategoriler" opened.
        let row = app.buttons["Elektrik"].firstMatch.frame
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: app.frame.maxX - 28, dy: row.midY)).tap()
        XCTAssertTrue(pad.waitForNonExistence(timeout: 5), "a tap beside the chips")
        amount.tap()
        XCTAssertTrue(pad.waitForExistence(timeout: 5))
        amount.typeText("5")
        app.buttons["Market"].firstMatch.tap()
        XCTAssertTrue(pad.waitForNonExistence(timeout: 5), "a category after the amount")
    }

    /// Deleting asks first and names the record; only the answer deletes it, and the bar brings it back.
    // covers: FR-STO-004, FR-STO-005
    @MainActor
    func testADeletedRecordCanBeBroughtBack() {
        let app = open("kayit")
        XCTAssertTrue(app.textFields["Tutar"].waitForExistence(timeout: 60))
        let delete = app.buttons["Sil"]
        for _ in 0..<4 where !delete.isHittable { app.swipeUp() }
        delete.tap()
        XCTAssertTrue(app.staticTexts["Ulaşım ve araç kaydı silinsin mi?"].waitForExistence(timeout: 8))
        keepPicture("silme-sorusu")
        let bar = app.staticTexts["Ulaşım ve araç kaydı silindi"]
        XCTAssertFalse(bar.exists, "it was deleted before the question was answered")
        app.answer("Kaydı sil")
        XCTAssertTrue(bar.waitForExistence(timeout: 8))
        keepPicture("geri-al")
        app.buttons["Geri al"].tap()
        XCTAssertTrue(bar.waitForNonExistence(timeout: 5))
    }
}
