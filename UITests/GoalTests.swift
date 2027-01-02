import UIKit
import XCTest

/// Hedef: adding money raises the lake, or fills a further goal's bowl. CI takes the pictures (scripts/ci/screens.sh).
final class GoalTests: XCTestCase {
    private let lake = Screen(name: "hedef", option: "-tab"), details = Screen(name: "ayrintilar", option: "-sheet")

    override func setUp() { continueAfterFailure = false }

    /// Like `XCUIApplication.open`, but things move: these tests see the drop fall and the sheet close.
    @MainActor
    private func open(_ screen: Screen, _ more: String...) -> XCUIApplication {
        let app = XCUIApplication.withoutSystemLog()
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

    /// 504.700 TL are missing in the sample.
    // covers: FR-GOL-002, FR-LAK-001
    @MainActor
    func testAFullLakeSaysSoOnBothPages() {
        let app = open(lake), amount = app.textFields.firstMatch
        app.buttons["Para ekle"].tap()
        XCTAssertTrue(amount.waitForExistence(timeout: 30))
        amount.typeText("504700")
        app.buttons["Ekle"].tap()
        XCTAssertTrue(element(app, saying: "Göl doldu").waitForExistence(timeout: 30), "the lake isn't full")
        keep(app, "hedef-doldu")
        app.buttons["Ayrıntılar"].tap()
        XCTAssertTrue(app.navigationBars["Ayrıntılar"].waitForExistence(timeout: 30))
        XCTAssertTrue(app.staticTexts["Göl doldu"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.sliders.firstMatch.exists, "it still asks how long it takes")
        keep(app, "ayrintilar-doldu")
    }

    // covers: FR-GOL-003
    @MainActor
    func testAnEmptyAmountIsNotAdded() {
        let app = open(Screen(name: "para-ekle", option: "-sheet"))
        XCTAssertTrue(app.textFields.firstMatch.waitForExistence(timeout: 30))
        app.buttons["Ekle"].tap()
        XCTAssertTrue(app.staticTexts["Bir sayı yaz."].waitForExistence(timeout: 10))
    }

    /// Like in every other form. Without an amount there is nothing to ask.
    // covers: FR-GOL-003, FR-STO-005
    @MainActor
    func testATypedAmountIsNotDroppedWithoutAsking() {
        let app = open(lake), amount = app.textFields.firstMatch
        app.buttons["Para ekle"].tap()
        XCTAssertTrue(amount.waitForExistence(timeout: 30))
        app.buttons["Vazgeç"].tap()
        XCTAssertTrue(amount.waitForNonExistence(timeout: 10), "an empty sheet didn't close at once")
        app.buttons["Para ekle"].tap()
        XCTAssertTrue(amount.waitForExistence(timeout: 30))
        amount.typeText("5000")
        app.buttons["Vazgeç"].tap()
        XCTAssertTrue(element(app, saying: "Yazdıkların silinsin mi?").waitForExistence(timeout: 10), "it didn't ask")
        XCTAssertTrue(amount.exists, "the amount is gone before the answer")
        app.buttons["Sil"].tap()
        XCTAssertTrue(amount.waitForNonExistence(timeout: 10), "the sheet stayed open")
        XCTAssertTrue(element(app, saying: "395.300").exists, "the dropped amount was added")
    }

    // covers: FR-GOL-005
    @MainActor
    func testAddedMoneyCanBeTakenBack() {
        let app = open(lake), amount = app.textFields.firstMatch, undo = app.buttons["Geri al"]
        app.buttons["Para ekle"].tap()
        XCTAssertTrue(amount.waitForExistence(timeout: 30))
        amount.typeText("5000")
        app.buttons["Ekle"].tap()
        XCTAssertTrue(undo.waitForExistence(timeout: 30), "nothing offers to take it back")
        XCTAssertTrue(element(app, saying: "400.300").exists, "the bar came before the new numbers")
        XCTAssertTrue(element(app, saying: "5.000 lira eklendi").exists)
        keep(app, "hedef-eklendi")
        undo.tap()
        XCTAssertTrue(element(app, saying: "395.300").waitForExistence(timeout: 10), "the money is still in")
        XCTAssertTrue(element(app, saying: "%43,9").exists)
        XCTAssertTrue(undo.waitForNonExistence(timeout: 5))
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

    /// The list hands taps to its ordinary rows in its own way, so they need a test besides the plus button.
    // covers: FR-LAK-004
    @MainActor
    func testATapOnAnOrdinaryRowDuringTheMomentOnlyFinishesIt() {
        let app = open(details, "-moment", "190")
        let edit = app.buttons["Hedefi düzenle"]
        XCTAssertTrue(edit.waitForExistence(timeout: 30))
        edit.tap()
        XCTAssertFalse(app.textFields.firstMatch.waitForExistence(timeout: 3), "the row opened its form")
        let filled = element(app, saying: "%40,0")
        for _ in 0..<6 where !filled.exists { app.swipeUp() }
        XCTAssertTrue(filled.exists, "the tap didn't finish the moment")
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
        XCTAssertTrue(element(app, saying: "Örnek tatil silinsin mi?").waitForExistence(timeout: 5), "the question doesn't name the goal")
        app.answer("Hedefi sil")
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

    /// Opened for the first time while the bar of another tab's deletion shows.
    // covers: FR-LAK-001, FR-STO-004
    @MainActor
    func testHedefOpensAtItsHeightUnderTheUndoBar() throws {
        let app = open(Screen(name: "kayit", option: "-sheet"))
        let delete = app.buttons["Sil"], button = app.buttons["Para ekle"], bar = app.buttons["Geri al"]
        for _ in 0..<4 where !(delete.exists && delete.isHittable) { app.swipeUp() }
        delete.tap()
        app.answer("Kaydı sil")
        XCTAssertTrue(bar.waitForExistence(timeout: 8))
        app.tabBars.buttons["Hedef"].tap()
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        let under = button.frame.minY
        try XCTSkipUnless(bar.exists, "too slow: the bar is gone")
        XCTAssertTrue(bar.waitForNonExistence(timeout: 20))
        XCTAssertEqual(button.frame.minY, under, accuracy: 1, "the lake changed its height")
    }

    // covers: FR-STO-004
    @MainActor
    func testALongPressOffersEditAndDelete() {
        let app = open(details)
        for name in ["Örnek Hisse C,", "Örnek tatil,"] {
            let row = element(app, saying: name)
            for _ in 0..<6 where !(row.exists && row.isHittable) { app.swipeUp() }
            row.press(forDuration: 1.5)
            XCTAssertTrue(app.buttons["Düzenle"].waitForExistence(timeout: 10), name)
            XCTAssertTrue(app.buttons["Sil"].exists, name)
            // Beside the menu: it closes and nothing else happens.
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()
            XCTAssertTrue(app.buttons["Düzenle"].waitForNonExistence(timeout: 10), name)
        }
    }

    /// Two taps push the page once, so one step back shows the lake; and it opens again.
    // covers: FR-GOL-004
    @MainActor
    func testTheDetailsOpenOnceAndAgain() {
        let app = open(lake)
        let more = app.buttons["Ayrıntılar"], title = app.navigationBars["Ayrıntılar"], back = title.buttons.firstMatch
        XCTAssertTrue(more.waitForExistence(timeout: 30))
        more.doubleTap()
        XCTAssertTrue(title.waitForExistence(timeout: 30))
        back.tap()
        XCTAssertTrue(title.waitForNonExistence(timeout: 10), "the page was pushed twice")
        XCTAssertTrue(app.buttons["Para ekle"].waitForExistence(timeout: 10))
        more.tap()
        XCTAssertTrue(title.waitForExistence(timeout: 30), "it didn't open again")
    }

    /// Back on the lake nobody sees the drop fall into the bowl, so nothing is left for a tap to finish.
    // covers: FR-LAK-004
    @MainActor
    func testGoingBackEndsTheMoment() {
        let app = open(details, "-moment", "190")
        let title = app.navigationBars["Ayrıntılar"]
        XCTAssertTrue(title.waitForExistence(timeout: 30))
        title.buttons.firstMatch.tap()
        XCTAssertTrue(title.waitForNonExistence(timeout: 10))
        app.buttons["Para ekle"].tap()
        XCTAssertTrue(app.textFields.firstMatch.waitForExistence(timeout: 30), "the tap only finished a moment that nobody sees")
    }

    /// Two sizes before the accessibility ones, the button already takes the room that the amounts need.
    // covers: NFR-A11Y-003
    @MainActor
    func testWithLargeTextTheButtonStandsUnderTheFurtherGoal() {
        let app = open(details, "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryXXL")
        let goal = element(app, saying: "Örnek tatil,"), add = app.buttons["Örnek tatil: para ekle"]
        for _ in 0..<8 where !(add.exists && add.isHittable) { app.swipeUp() }
        XCTAssertGreaterThanOrEqual(add.frame.minY, goal.frame.maxY - 1)
    }

    /// iOS draws this label on glass over the water, so the colour check can't know how it comes out. Only in light:
    /// on CI the app stays light when a test sets `XCUIDevice.appearance`. The pictures job shows dark.
    // covers: NFR-A11Y-001
    @MainActor
    func testTheSelectedTabCanBeReadOverTheWater() throws {
        continueAfterFailure = true
        for isLargest in [false, true] {
            let place = isLargest ? "largest text" : "normal text"
            let app = XCUIApplication.open(lake, largestText: isLargest)
            let tab = app.tabBars.buttons["Hedef"]
            XCTAssertTrue(tab.waitForExistence(timeout: 30), place)
            let label = tab.screenshot()
            let contrast = try XCTUnwrap(label.image.cgImage?.contrastOfItsLabel, place)
            let picture = XCTAttachment(screenshot: label)
            picture.name = "tab-label\(isLargest ? "-xxl" : "")"
            picture.lifetime = .keepAlways
            add(picture)
            print("TAB LABEL \(place): \(String(format: "%.2f", contrast)):1")
            XCTAssertGreaterThanOrEqual(contrast, 4.5, place)
        }
    }

    /// On iOS 26 the app asks for a dark bar while the water is under it. If that look stayed on the next tab, or didn't
    /// come back with the lake, the name couldn't be read there. Each picture is taken when the glass has come to rest.
    // covers: NFR-A11Y-001
    @MainActor
    func testTheSelectedTabCanBeReadAfterEveryChange() throws {
        continueAfterFailure = true
        let app = XCUIApplication.open(Screen(name: "ozet", option: "-tab"))
        var step = 0
        func measure(_ name: String, _ place: String) throws {
            step += 1
            let tab = app.tabBars.buttons[name]
            XCTAssertTrue(tab.isSelected, "\(step) \(place): not selected")
            var label = tab.screenshot(), before = Data()
            for _ in 0..<10 where label.pngRepresentation != before {
                before = label.pngRepresentation
                Thread.sleep(forTimeInterval: 0.5)
                label = tab.screenshot()
            }
            keep(app, "tab-\(step)-\(place)")
            let contrast = try XCTUnwrap(label.image.cgImage?.contrastOfItsLabel, place)
            print("TAB LABEL \(step) \(place): \(String(format: "%.2f", contrast)):1")
            XCTAssertGreaterThanOrEqual(contrast, 4.5, "\(step) \(place)")
        }
        for name in ["Hedef", "Aylar", "Hedef", "Yatırım", "Hedef", "Borç", "Hedef", "Özet", "Hedef"] {
            app.tabBars.buttons[name].tap()
            try measure(name, name)
        }
        app.buttons["Ayrıntılar"].tap()
        XCTAssertTrue(app.navigationBars["Ayrıntılar"].waitForExistence(timeout: 30))
        try measure("Hedef", "Ayrıntılar")
        app.navigationBars["Ayrıntılar"].buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["Para ekle"].waitForExistence(timeout: 30))
        try measure("Hedef", "back on the lake")
    }

    /// Pictures only: the mark where there is little air above the water. CI's strip shows it at 49%.
    // covers: FR-LAK-004
    @MainActor
    func testPicturesOfTheMarkInLittleAir() {
        keep(open(lake, "-moment", "560", "-filled", "95"), "moment-lake-95")
        // In a full bowl only the fall is seen: across the ring, into the water.
        for (time, filled, name) in [("560", "0", "moment-bowl-40"), ("300", "85", "moment-bowl-85"), ("250", "100", "moment-bowl-100")] {
            let app = open(details, "-moment", time, "-filled", filled)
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

private extension CGImage {
    /// For the picture of a tab, an icon with its label below: the contrast between the most frequent colour behind
    /// the label and the pixel that differs most from it. The letters are thin, so that one is their full colour.
    var contrastOfItsLabel: Double? {
        let area = CGRect(x: width / 5, y: height * 62 / 100, width: width * 3 / 5, height: height * 30 / 100)
        guard let label = cropping(to: area), let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let columns = label.width, rows = label.height
        var bytes = [UInt8](repeating: 0, count: columns * rows * 4)
        let isDrawn = bytes.withUnsafeMutableBytes { memory in
            guard let context = CGContext(
                data: memory.baseAddress, width: columns, height: rows, bitsPerComponent: 8, bytesPerRow: columns * 4,
                space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
            ) else { return false }
            context.draw(label, in: CGRect(x: 0, y: 0, width: columns, height: rows))
            return true
        }
        guard isDrawn else { return nil }
        var counts: [[UInt8]: Int] = [:]
        for pixel in stride(from: 0, to: bytes.count, by: 4) { counts[Array(bytes[pixel..<pixel + 3]), default: 0] += 1 }
        guard let ground = counts.max(by: { $0.value < $1.value })?.key else { return nil }
        return counts.keys.map { Self.contrast($0, ground) }.max()
    }

    private static func contrast(_ one: [UInt8], _ other: [UInt8]) -> Double {
        let light = max(luminance(one), luminance(other)), dark = min(luminance(one), luminance(other))
        return (light + 0.05) / (dark + 0.05)
    }

    /// WCAG 2.2, relative luminance.
    private static func luminance(_ colour: [UInt8]) -> Double {
        let parts = colour.map { byte -> Double in
            let part = Double(byte) / 255
            return part <= 0.04045 ? part / 12.92 : pow((part + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * parts[0] + 0.7152 * parts[1] + 0.0722 * parts[2]
    }
}
