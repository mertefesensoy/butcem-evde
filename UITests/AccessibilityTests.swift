import XCTest

/// Runs Apple's accessibility audit on every built screen, from top to bottom. What it finds and we accept
/// is in AuditExceptions.swift and nowhere else.
final class AccessibilityTests: XCTestCase {
    // covers: NFR-A11Y-002
    @MainActor
    func testEveryScreenPassesTheAudit() throws {
        try auditEveryScreen(largestText: false)
    }

    // covers: NFR-A11Y-003
    @MainActor
    func testEveryScreenPassesTheAuditAtTheLargestText() throws {
        try auditEveryScreen(largestText: true)
    }

    @MainActor
    private func auditEveryScreen(largestText: Bool) throws {
        continueAfterFailure = true
        // At the largest size no text can grow any more, so there is nothing to ask about growing.
        let types = largestText ? XCUIAccessibilityAuditType.all.subtracting(.dynamicType) : .all
        // The audit answers these two by going through all text sizes, and a list that has been scrolled loses
        // its place at the first step. The recording of run 52687650605 shows Özet's year table and the last lines
        // of Özet and Yatırım leave the display before they have grown. The audit then calls them unsupported or
        // clipped, often without an element, judges the contrast of a text where another one stands by now, and the
        // next swipe starts far above. So it is asked at the top only, and on every other page the texts themselves
        // are measured.
        let growing: XCUIAccessibilityAuditType = [.dynamicType, .textClipped]
        for screen in try Screen.built().flatMap({ [$0, $0, $0, $0] }) {
            XCTContext.runActivity(named: screen.name) { _ in
                let started = Date.now
                let findings = Findings()
                let pages = eachPage(of: screen, largestText: largestText) { app, page in
                    findings.measureButtons(page)
                    page.probe()
                    keep(page.picture, as: "\(screen.name)\(largestText ? "-xxl" : "")-page\(page.number)")
                    audit(app, page, for: page.number == 1 ? types : types.subtracting(growing), findings)
                    if page.number > 1 && !largestText { findings.measure(page) }
                    return leftInPlace(app, page)
                }
                checkGrowth(findings.toMeasure, on: screen)
                print("AUDITED \(screen.name) largest=\(largestText), \(pages) pages in \(Int(Date.now.timeIntervalSince(started))) s")
            }
        }
    }

    /// The audit sees only what is on the display, so this swipes on until the texts stay where they are.
    /// Pictures can't tell that: a cursor blinks and a scroll bar fades. Returns the number of pages.
    @MainActor @discardableResult
    private func eachPage(of screen: Screen, largestText: Bool, look: @MainActor (XCUIApplication, AuditedPage) -> Bool) -> Int {
        let app = XCUIApplication.open(screen, largestText: largestText, keyboard: false)
        let size = largestText ? "largest text" : "normal text"
        var page = AuditedPage.atRest(app, screen, number: 1, size: size)
        while look(app, page) {
            guard page.number < 20 else {
                XCTFail("\(page.place): still something new, so nobody looked at the end of this screen")
                break
            }
            guard let next = nextPage(app, after: page) else { break }
            page = next
        }
        return page.number
    }

    /// Swipes on. Nil when the screen has ended. A busy Mac can lose a swipe or bring it late: in run 52771219805
    /// Özet seemed to end after its first page. So nothing may have moved after a second look, which shows a late
    /// swipe before the next one could skip a page, and after a second swipe either.
    @MainActor
    private func nextPage(_ app: XCUIApplication, after page: AuditedPage) -> AuditedPage? {
        func look() -> AuditedPage { AuditedPage.atRest(app, page.screen, number: page.number + 1, size: page.size) }
        app.swipeUp()
        let first = look()
        if first.texts != page.texts { return first }
        let second = look()
        if second.texts != page.texts {
            print("AUDIT \(page.place): the swipe came late")
            return second
        }
        app.swipeUp()
        let third = look()
        if third.texts == page.texts { return nil }
        print("AUDIT \(page.place): the first swipe got lost")
        return third
    }

    /// Whether the list still stands where it stood before the audit. If not, the next swipe only makes up for it:
    /// in run 52697890007 eight screens never came to their end, and Ayarlar showed the same page three times with
    /// more below it. So "nothing new after a swipe" can't be trusted then, and the screen fails at once. On the
    /// first page the audit does go through the text sizes, but there a list can't go back any further.
    @MainActor
    private func leftInPlace(_ app: XCUIApplication, _ page: AuditedPage) -> Bool {
        guard let moved = AuditedPage.atRest(app, page.screen, number: page.number, size: page.size).whatMoved(since: page) else { return true }
        if page.number == 1 {
            print("AUDIT \(page.place): after the audit \(moved)")
            return true
        }
        fail("\(page.place): after the audit \(moved), so nobody looked at the end of this screen")
        return false
    }

    /// The audit gives up after about 15 seconds, and a busy machine needs longer for a full page (run
    /// 52682546320). Then each type gets one more try alone, which is quicker. One that doesn't finish even so
    /// is a failure: nobody has looked. Only contrast can be judged without the audit (`measureContrast`).
    @MainActor
    private func audit(_ app: XCUIApplication, _ page: AuditedPage, for types: XCUIAccessibilityAuditType, _ findings: Findings) {
        func run(_ types: XCUIAccessibilityAuditType) throws {
            try app.performAccessibilityAudit(for: types) { issue in
                self.report(Finding(issue), page, findings)
                return true // reported here, with the screen's name
            }
        }
        do {
            try run(types)
        } catch {
            print("AUDIT again, one type at a time: \(page.place): \(error.localizedDescription)")
            for (type, name) in XCUIAccessibilityAuditType.names where types.contains(type) {
                do { try run(type) } catch {
                    if type == .contrast { measureContrast(page) } else { fail("\(page.place): the audit for \(name) didn't finish: \(error.localizedDescription)") }
                }
            }
        }
    }

    /// In place of an audit for contrast that didn't finish: every text of the page has to have the 4.5 to 1 that
    /// WCAG asks for in the picture. One that can't be measured fails too. What lies under a bar isn't asked, as
    /// with the audit's own findings; it was on the page before, or comes on the next one.
    @MainActor
    private func measureContrast(_ page: AuditedPage) {
        let texts = page.textsInTheOpen
        var lowest = Double.infinity
        for text in texts {
            guard let ratio = page.contrast(of: text)?.ratio else {
                fail("\(page.place): the audit for contrast didn't finish, and \"\(text.label)\" can't be measured; in its place: \(page.whatIsInTheWay(of: text))")
                continue
            }
            lowest = min(lowest, ratio)
            if ratio < 4.5 { fail(String(format: "%@: \"%@\" has a contrast of only %.1f to 1", page.place, text.label, ratio)) }
        }
        guard !texts.isEmpty else { return fail("\(page.place): the audit for contrast didn't finish, and there is no text to measure") }
        print(String(format: "AUDIT measured: %@: contrast of %d texts, because the audit didn't finish; the lowest has %.1f to 1", page.place, texts.count, lowest))
    }

    @MainActor
    private func report(_ finding: Finding, _ page: AuditedPage, _ findings: Findings) {
        var finding = finding
        var what = "\(page.place): \(finding.what)"
        if finding.type == .contrast, let element = finding.element {
            finding.contrast = page.contrast(of: element) ?? (page.isPartOfBar(element) ? findings.buttons[element.name] : nil)
            what += finding.contrast.map { String(format: " Measured in the picture of page %d: %.1f to 1.", $0.page, $0.ratio) }
                ?? (page.isOnDisplay(element.frame) ? " Not measured: another text lies in its place: \(page.whatIsInTheWay(of: element))." : " Not measured: it isn't on the display.")
        }
        // Without an element, nobody knows whether it's the same one on the next page.
        let key = finding.element == nil ? "\(finding.key) \(page.number)" : finding.key
        if let exception = AuditException.all.first(where: { $0.covers(finding, page) }) {
            if findings.accepted.insert(key).inserted { print("AUDIT accepted: \(what): \(exception.why)") }
        } else if finding.type == .dynamicType, let element = finding.element, !element.label.isEmpty {
            // Whether it grows can be measured, so the audit doesn't have the last word: checkGrowth.
            findings.toMeasure[element.name] = GrowingText(height: element.frame.height, what: what, isDoubted: true)
        } else if findings.failed.insert(key).inserted {
            fail(what)
            if finding.element == nil { print("AUDIT on the page: \(page.texts.joined(separator: ", "))") }
        }
    }

    /// The audit calls many texts "partially unsupported" that do grow. So the screen is opened once more at
    /// the largest text, and a text that isn't clearly taller there than at the normal size is a failure.
    @MainActor
    private func checkGrowth(_ texts: [String: GrowingText], on screen: Screen) {
        guard !texts.isEmpty else { return }
        var largest: [String: CGFloat] = [:]
        // At the largest text this state's bar covers the lower half, where a swipe begins, so nobody gets further down
        // here. What stands under the bar is Özet, and there is no bar on that one.
        let places = screen.name == "yatirim-kaydi" ? [screen, Screen(name: "ozet", option: "-tab")] : [screen]
        for place in places where !texts.keys.allSatisfy({ largest[$0] != nil }) {
            eachPage(of: place, largestText: true) { _, page in
                for (name, height) in page.heights { largest[name] = max(largest[name] ?? 0, height) }
                return !texts.keys.allSatisfy { largest[$0] != nil }
            }
        }
        var grown = 0
        for (name, text) in texts.sorted(by: { $0.key < $1.key }) {
            guard let height = largest[name] else {
                // The app shows some things differently there, such as Özet's year table as a list.
                let missing = "\(text.what) It isn't on the screen at the largest text, so nobody knows whether it grows."
                if text.isDoubted { fail(missing) } else { print("AUDIT not measured: \(missing)") }
                continue
            }
            let sizes = "\(Int(text.height)) points high, \(Int(height)) at the largest text"
            if height < text.height * 1.3 {
                fail("\(text.what) It hardly grows: \(sizes).")
            } else if text.isDoubted {
                print("AUDIT accepted: \(text.what): it does grow: \(sizes)")
            } else {
                grown += 1
            }
        }
        print("AUDIT measured: \(screen.name): \(grown) texts below the first page grow")
    }

    @MainActor
    private func fail(_ what: String) {
        print("AUDIT failed: \(what)")
        XCTFail(what)
    }

    @MainActor
    private func keep(_ picture: XCUIScreenshot, as name: String) {
        let attachment = XCTAttachment(screenshot: picture)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}

/// A text whose height is compared at the normal and at the largest text size.
private struct GrowingText {
    let height: CGFloat
    let what: String
    /// The audit says that it doesn't grow, so it has to be found and measured.
    let isDoubted: Bool
}

/// What the audit said about one screen so far. The same finding on the next page is said once; one that was
/// accepted on a page can still fail on another.
@MainActor
private final class Findings {
    var accepted: Set<String> = []
    var failed: Set<String> = []
    /// By `Finding.Element.name`.
    var toMeasure: [String: GrowingText] = [:]
    /// The buttons of the navigation bar, by name, each on the first page where no other text is behind it.
    private(set) var buttons: [String: MeasuredContrast] = [:]

    func measureButtons(_ page: AuditedPage) {
        for button in page.inBars where button.type == .button && buttons[button.name] == nil {
            buttons[button.name] = page.contrast(of: button)
        }
    }

    func measure(_ page: AuditedPage) {
        let text = "\(XCUIElement.ElementType.staticText.rawValue) "
        for (name, height) in page.heights where name.hasPrefix(text) && toMeasure[name] == nil {
            toMeasure[name] = GrowingText(height: height, what: "\(page.place): \"\(name.dropFirst(text.count))\".", isDoubted: false)
        }
    }
}
