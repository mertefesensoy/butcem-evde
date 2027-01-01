import UIKit
import XCTest

/// A finding of the accessibility audit that the tests let through. All of them are in `all`, each with the
/// reason, so that a reviewer can disagree in one place. An exception is for a mistake of the audit or for
/// something iOS draws; a real finding is fixed instead.
struct AuditException {
    let why: String
    let covers: @MainActor (Finding, AuditedPage) -> Bool

    static var all: [AuditException] {
        [
            AuditException(why: "it lies under a bar of iOS, and the audit measures it through the glass") { finding, page in
                guard finding.type == .contrast else { return false }
                guard let element = finding.element else { return !page.textsUnderBars.isEmpty }
                return !page.isPartOfBar(element) && page.isUnderBar(element.frame)
            },
            // Run 53021719002, at the largest text: on the first page of Kayıt 2 of the 156 points of "Kredi kartı ödemesi" are
            // on the display, so there is nothing of it but white. All other texts there have 5.3 to 1 or more. This measures
            // them each time, because the audit doesn't say which one it means.
            AuditException(why: "it names no text; in its picture every text has at least the 4.5 to 1 that WCAG asks for, except one that has only just begun at the edge of the display and comes whole on the next page") { finding, page in
                finding.type == .contrast && finding.element == nil && page.hasTextOnlyBegun && page.everyTextHasContrast
            },
            // Run 52707617621: "Fon" on the second page of Özet, 22 points high and 22 points above the top edge.
            AuditException(why: "it isn't on the display, so there is no colour to see") { finding, page in
                finding.type == .contrast && finding.element.map { !page.isOnDisplay($0.frame) } == true
            },
            // ReadingLine keeps a line under a number, so that nothing jumps when it fills.
            AuditException(why: "an empty line that only keeps its place: no colour to measure, no letters that could grow") { finding, _ in
                (finding.type == .contrast || finding.type == .dynamicType)
                    && finding.element.map { $0.type == .staticText && $0.label.isBlank && !$0.label.isEmpty } == true
            },
            // The log has the number each time. In dark, the pictures of run 52687650605 gave 13.9 to 1 for "Vazgeç"
            // and "Kaydet" and 6.5 to 1 for "Ayrıntılar".
            AuditException(why: "a button on the navigation bar's glass, and its picture has at least the 4.5 to 1 that WCAG asks for") { finding, page in
                guard finding.type == .contrast, let button = finding.element, button.type == .button, page.isPartOfBar(button),
                      let contrast = finding.contrast else { return false }
                return ["Vazgeç", "Kaydet", "Ayrıntılar", "Ekle", "Bitti", "Yükle"].contains(button.label) && contrast.ratio >= 4.5
            },
            // Run 52697890007. Borç has the same "Kalan borç", and there the audit has nothing to say about it.
            // One line of this style (49 points at the largest text) is 58.5 points high. The log rounds a frame outwards
            // and so says 59 or 60, depending on where the text stands (run 52826399575); compare the real frame.
            // The widths are what iOS gives the words when they have room: 219 and 235 in the log, and 195 for "Net varlık"
            // in run 52946926683, whose pictures show it whole on the iPhone 17e and the 17 Pro Max. The two about money in
            // hand are in the same column: 228 and 256 in run 53124822667, and whole in its picture.
            AuditException(why: "it is whole: it is as high as one line of its style at the largest text, and as wide as its words need") { finding, page in
                guard finding.type == .textClipped, page.isSummary, let text = finding.element else { return false }
                let widths: [String: CGFloat] = ["Kalan borç": 218, "70.100 TL": 234, "Net varlık": 194, "Eldeki para": 227, "-12.400 TL": 255]
                return widths[text.label].map { text.frame.width > $0 && text.frame.height > 58 } == true
            },
            // Run 52901273227: twice in 91 audits of this page. The picture of iOS 26.5 at the largest text has every
            // letter, and the audit has nothing to say about "Elindeki katkı" above it, in the same style.
            AuditException(why: "it is whole: it is as high as one line of its style at the largest text, and as wide as its words need") { finding, page in
                guard finding.type == .textClipped, page.screen.name == "ayrintilar", page.number == 1, let text = finding.element else { return false }
                return text.label == "Hedef hesabı" && text.frame.width > 297 && text.frame.height > 62
            },
            // Run 52946926683. On the iPhone 17e its lower half lies under the tab bar on page 1 and its upper half under
            // the title on page 2. On the 17 Pro Max it stands in the open at the same size: every letter, 282 points wide.
            AuditException(why: "it is whole: it is as high as one line of its style at the largest text, and as wide as its words need") { finding, page in
                guard finding.type == .textClipped, page.screen.name == "yatirim", page.number == 1, let text = finding.element else { return false }
                return text.label == "Toplam getiri" && text.frame.width > 286 && text.frame.height > 62
            },
            // Run 53124822667: every letter in the picture. On the SE the same words take two lines.
            AuditException(why: "it is whole: it is as high as one line of its style at the largest text, and as wide as its words need") { finding, page in
                guard finding.type == .textClipped, page.screen.name == "eldeki-para", page.number == 1, let text = finding.element else { return false }
                return text.label == "Şimdi görünen" && text.frame.width > 323 && text.frame.height > 62
            },
            // The sheet is as high as its content needs. Its text was another one until money in hand came; that one is
            // whole at every text size in the recording of run 52707617621. This one is whole in the pictures of run
            // 53124822667: two lines at the normal size, 45 points, and five at the largest, 267 points.
            AuditException(why: "it is whole: it is as high as the two lines that it needs, or five at the largest text, and the sheet grows with it") { finding, page in
                guard finding.type == .textClipped, page.screen.name == "para-ekle", let text = finding.element else { return false }
                return text.label.hasPrefix("Eldeki parandan hedef hesabına geçer.") && text.frame.height > (page.size == "largest text" ? 265 : 43)
            },
            // The sheet is low, so the texts of Hedef can be read above it, and iOS keeps them from VoiceOver while the
            // sheet is open. The audit doesn't say which text it means, so this looks whether the sheet's own are there.
            // It wasn't the hidden "TL": Yeni kayıt hid one too, and run 52713515208 had no such finding there.
            AuditException(why: "every text of the sheet is there for VoiceOver; the others belong to the screen behind it, which iOS closes off while a sheet is open") { finding, page in
                guard finding.type == .elementDetection, finding.element == nil, page.screen.name == "para-ekle" else { return false }
                return ["Tutar", "TL"].allSatisfy({ page.labels.contains($0) }) && page.labels.contains { $0.hasPrefix("Eldeki parandan hedef hesabına geçer.") }
                    && ["Vazgeç", "Para ekle", "Ekle"].allSatisfy { name in page.inBars.contains { $0.label == name } }
            },
            // Run 52730900202, page 3 of Ayarlar; run 52697890007, page 3 of Kategori. Each run's own picture shows the
            // words that its log lists for VoiceOver, and in both a text has scrolled half under the title.
            AuditException(why: "nothing on this page is hidden from VoiceOver; its picture was compared with its texts word for word") { finding, page in
                let compared = [
                    "ayarlar": ["Hatırlatmalar", "Taksitleri hatırlat", "Bildirimde tutar yazmaz."],
                    "kategoriler": ["Eğitim", "Tatil ve eğlence", "Vergi ve sigorta"],
                ]
                guard finding.type == .elementDetection, finding.element == nil, !page.textsUnderBars.isEmpty else { return false }
                return compared[page.screen.name]?.allSatisfy { page.labels.contains($0) } == true
            },
            // Run 52962560853, at the largest text: 12.5 to 1. White on the lake, 24 points under the title and so in the
            // open. The run before it, 52962035795, had nothing to say about the same page.
            AuditException(why: "white on the water, and its picture has at least the 4.5 to 1 that WCAG asks for") { finding, page in
                finding.type == .contrast && page.isSummary && (finding.contrast?.ratio ?? 0) >= 4.5
                    && finding.element?.label.hasPrefix("Sahip olduklarının toplamı") == true
            },
            // Run 52730900202, at the largest text: 5.3 to 1. The other footers have the same grey on the same ground,
            // and the audit has nothing to say about them.
            AuditException(why: "its picture has at least the 4.5 to 1 that WCAG asks for, like every other footer with these colours") { finding, page in
                finding.type == .contrast && page.screen.name == "para-ekle" && (finding.contrast?.ratio ?? 0) >= 4.5
                    && finding.element?.label.hasPrefix("Eldeki parandan hedef hesabına geçer.") == true
            },
            // The audit goes through all text sizes at the top of a screen and doubts one text there without saying which.
            // The recording has every size on iOS 27.2; at the largest one, the pictures of iOS 26.5 were looked at too.
            // The three are named by what stands on them, so look at them again when that changes.
            AuditException(why: "the recording of run 52707617621 shows every text at the top of this screen whole at every text size") { finding, page in
                let looked = [
                    "yeni-kayit": ["Tutar", "TL", "Elektrik", "Diğer", "Kira", "Kredi kartı ödemesi"],
                    "kayit": ["Tutar", "TL", "Ulaşım ve araç", "Diğer", "Elektrik", "Kira"],
                    "ayrintilar": ["Örnek araç", "Fiyatı", "Elindeki katkı", "Hedef hesabı", "Kalan"],
                ]
                guard finding.type == .textClipped, finding.element == nil, page.number == 1 else { return false }
                return looked[page.screen.name]?.allSatisfy { page.labels.contains($0) } == true
            },
            // The same finding, and it was there before the file name lost its ".json" (run 52947197388). No recording has the
            // shorter name at the sizes between the normal and the largest one.
            AuditException(why: "every text at the top of this screen is whole at the normal and the largest text on three iPhones (pictures of run 52946926683), and only the counts of one or two digits are held to one line; the others get more lines") { finding, page in
                guard finding.type == .textClipped, finding.element == nil, page.number == 1, page.screen.name == "yedek-yukle" else { return false }
                return ["Bütçem Evde yedek 2026-12-29", "138 kayıt", "Ne olacak?", "Eklenecek", "Değişecek"].allSatisfy { page.labels.contains($0) }
            },
            // Seen on iOS 27.2 only, on page 7 of Ayarlar (runs 52926076486 and 52946926683). The title is black. The darkest
            // spot in a row above or below its letters gives 11 to 1. `contrast(of:)` can't say that: it wants to be alone.
            AuditException(why: "iOS draws this title on its own glass, over a text that has scrolled behind it, and in the picture of run 52946926683 it has 11 to 1 against the darkest spot beside it") { finding, page in
                guard finding.type == .contrast, page.screen.name == "ayarlar", let title = finding.element, title.type == .staticText else { return false }
                return title.label == "Ayarlar" && page.isPartOfBar(title) && !page.textsUnderBars.isEmpty
            },
            // Run 52697890007: "Haziran" right above the tab bar with 20.9 to 1, "= 128 TL" right under the title with 6.0.
            AuditException(why: "it stands right beside a bar, where iOS fades what scrolls by, and its picture has at least the 4.5 to 1 that WCAG asks for") { finding, page in
                guard finding.type == .contrast, let text = finding.element, let contrast = finding.contrast else { return false }
                return page.isBesideBar(text.frame) && contrast.ratio >= 4.5
            },
            // Run 52869338767: the edge of the display went through "Hedefi kaldır" on page 2 of the goal form. The picture
            // has 5.6 to 1, and the audit has nothing to say about the whole word on page 3.
            AuditException(why: "the edge of the display cuts it, so the audit sees half letters, and its picture has at least the 4.5 to 1 that WCAG asks for") { finding, page in
                guard finding.type == .contrast, let text = finding.element, let contrast = finding.contrast else { return false }
                return page.isCutByEdge(text.frame) && contrast.ratio >= 4.5
            },
            // Run 52962035795: 21 points. It is part of `searchable`, and an app can't change it.
            AuditException(why: "iOS draws the button that clears its own search field, and the keyboard's delete key does the same") { finding, page in
                finding.type == .hitRegion && page.screen.name == "aylar-ara"
                    && finding.element.map { $0.type == .button && $0.label == "Metni sil" } == true
            },
            AuditException(why: "iOS draws the buttons of a navigation bar and limits how far they grow") { finding, page in
                finding.type == .dynamicType && finding.element.map { $0.type == .button && page.isPartOfBar($0) } == true
            },
            // YearComparison hides the names and the years of its table. The audit doesn't say which text it means,
            // so this looks whether the amounts really say them. TwelveMonthsChart hides its legend and its hint.
            AuditException(why: "in the year table the names and years are hidden from VoiceOver, because each amount says both; beside the chart the legend and the hint are, because the bars speak") { finding, page in
                guard finding.type == .elementDetection, finding.element == nil, page.isSummary else { return false }
                let rows = ["Tasarruf oranı", "Aylık ort. gelir", "Aylık ort. gider", "Aylık ort. yatırım"]
                let amounts = page.labels.filter { $0.contains(", 2025, ") || $0.contains(", 2026, ") }
                let isTableSaid = rows.allSatisfy { row in ["2025", "2026"].allSatisfy { year in amounts.contains { $0.hasPrefix("\(row), \(year), ") } } }
                return amounts.isEmpty ? page.labels.contains("Son 12 ayın geliri, gideri ve yatırımı") : isTableSaid
            },
            // Without an element, it can only be a month when the chart is there and every real control is large enough.
            AuditException(why: "a month's value in the chart, for VoiceOver; nobody has to hit it") { finding, page in
                let months = ["Oca", "Şub", "Mar", "Nis", "May", "Haz", "Tem", "Ağu", "Eyl", "Eki", "Kas", "Ara"]
                guard finding.type == .hitRegion, page.isSummary else { return false }
                guard let element = finding.element else { return months.allSatisfy { page.labels.contains($0) } && page.smallControls.isEmpty }
                return element.type == .other && months.contains(element.label)
            },
        ]
    }
}

/// One thing the audit says, read once: every question to an `XCUIElement` goes to the app again.
struct Finding {
    struct Element {
        let label: String
        let type: XCUIElement.ElementType
        let frame: CGRect
        /// Finds the same text at another size.
        var name: String { "\(type.rawValue) \(label)" }
    }

    let type: XCUIAccessibilityAuditType
    let element: Element?
    let what: String
    /// The same for the same finding on another page.
    let key: String
    /// Of a contrast finding: what the picture says about this element, when it can be measured.
    var contrast: MeasuredContrast?

    @MainActor
    init(_ issue: XCUIAccessibilityAuditIssue) {
        type = issue.auditType
        // One question for all three values; each costs seconds on a busy machine.
        element = issue.element.map { found in
            if let shot = try? found.snapshot() { return Element(label: shot.label, type: shot.elementType, frame: shot.frame) }
            return Element(label: found.label, type: found.elementType, frame: found.frame)
        }
        let named = element.map { "\"\($0.label)\" type=\($0.type.rawValue) \($0.frame.integral)" } ?? "no element"
        what = "\(issue.compactDescription) [\(issue.auditType.name)] \(named). \(issue.detailedDescription)"
        // Elements without a name differ only by their place.
        key = "\(issue.auditType.name) \(issue.compactDescription) \(element.map { $0.label.isEmpty ? named : $0.name } ?? "no element")"
    }
}

/// How much a text differs from what is behind it, by WCAG, and on which page of its screen that was measured.
struct MeasuredContrast {
    let ratio: Double
    let page: Int
}

/// What was on the display when the audit looked at it.
struct AuditedPage {
    let screen: Screen
    /// Özet, also in the states that are opened by a name of their own: the same card, rows and chart.
    var isSummary: Bool { ["ozet", "eldeki-para-sor", "eldeki-para-eksi", "yatirim-kaydi"].contains(screen.name) }
    let number: Int
    let size: String
    let place: String
    let picture: XCUIScreenshot
    /// Every labelled element that has nothing inside it, outside the bars.
    private let found: [Finding.Element]
    /// The greatest height of each labelled element outside the bars, by `Finding.Element.name`.
    let heights: [String: CGFloat]
    /// Whatever has a label in a navigation bar or a tab bar.
    let inBars: [Finding.Element]
    /// Each bar, and the strip up to the edge of the display, where iOS fades what scrolls by.
    private let bars: [CGRect]
    private let hasKeyboard: Bool
    private let display: CGRect

    var labels: [String] { found.map(\.label) }
    /// Every text with its place.
    var texts: [String] { found.map { "\"\($0.label)\" \($0.frame.integral)" } }
    var textsUnderBars: [String] { found.filter { isUnderBar($0.frame) }.map(\.label) }

    /// A list still glides or springs back after a swipe, and an audit then measures a text where it no longer
    /// is. So this waits until two looks in a row see the same, without a keyboard: what lies under it can't be
    /// judged, and the audit has findings about iOS's keys.
    @MainActor
    static func atRest(_ app: XCUIApplication, _ screen: Screen, number: Int, size: String) -> AuditedPage {
        var page = AuditedPage(app, screen, number: number, size: size)
        for _ in 1...10 {
            let next = AuditedPage(app, screen, number: number, size: size)
            if next.texts == page.texts, !next.hasKeyboard { return next }
            page = next
        }
        if page.hasKeyboard { XCTFail("\(page.place): the keyboard is open, so nobody sees what lies under it") }
        print("AUDIT \(page.place): never at rest")
        return page
    }

    @MainActor
    private init(_ app: XCUIApplication, _ screen: Screen, number: Int, size: String) {
        self.screen = screen
        self.number = number
        self.size = size
        place = "\(screen.name) \(size) page \(number)"
        var display = CGRect.zero, bars: [CGRect] = [], hasKeyboard = false
        var found: [Finding.Element] = [], inBars: [Finding.Element] = [], heights: [String: CGFloat] = [:]
        func walk(_ element: any XCUIElementSnapshot, inBar: Bool) {
            let type = element.elementType, frame = element.frame
            if type == .keyboard { hasKeyboard = true }
            if type == .navigationBar {
                bars.append(CGRect(x: frame.minX, y: display.minY, width: frame.width, height: frame.maxY - display.minY))
            } else if type == .tabBar {
                bars.append(CGRect(x: frame.minX, y: frame.minY, width: frame.width, height: display.maxY - frame.minY))
            }
            let inBar = inBar || type == .navigationBar || type == .tabBar
            if !element.label.isBlank, element.identifier != "ready" {
                let one = Finding.Element(label: element.label, type: type, frame: frame)
                if inBar {
                    inBars.append(one)
                } else {
                    heights[one.name] = max(heights[one.name] ?? 0, frame.height)
                    if element.children.isEmpty { found.append(one) }
                }
            }
            for child in element.children { walk(child, inBar: inBar) }
        }
        do {
            let whole = try app.snapshot()
            display = whole.frame
            walk(whole, inBar: false)
        } catch {
            XCTFail("\(place): the display couldn't be read: \(error.localizedDescription)")
        }
        picture = app.screenshot()
        self.display = display
        self.bars = bars
        self.hasKeyboard = hasKeyboard
        self.found = found
        self.inBars = inBars
        self.heights = heights
    }

    /// Which text of `earlier` stands elsewhere by now, and how far away. A long list may load or drop rows that
    /// nobody sees, so only texts that were on the display count, and only names that are there once.
    func whatMoved(since earlier: AuditedPage) -> String? {
        let now = onlyOnce, before = earlier.onlyOnce.values.filter { $0.frame.intersects(earlier.display) }
        var farthest: (label: String, by: CGFloat)?
        for text in before {
            guard let same = now[text.name] else { continue }
            let by = same.frame.minY - text.frame.minY
            if abs(by) >= abs(farthest?.by ?? 0) { farthest = (text.label, by) }
        }
        guard let farthest else { return before.isEmpty ? nil : "none of its texts is there any more" }
        guard abs(farthest.by) > 2 else { return nil }
        return "\"\(farthest.label)\" stands \(Int(abs(farthest.by).rounded())) points further \(farthest.by > 0 ? "down" : "up")"
    }

    private var onlyOnce: [String: Finding.Element] {
        Dictionary(grouping: found, by: \.name).compactMapValues { $0.count == 1 ? $0.first : nil }
    }

    /// A text that has scrolled behind a bar lies in the bar's frame too, so the place alone doesn't tell.
    func isPartOfBar(_ element: Finding.Element) -> Bool {
        inBars.contains { $0.name == element.name && $0.frame.intersects(element.frame) }
    }

    func isOnDisplay(_ frame: CGRect) -> Bool { frame.intersects(display) }

    /// Partly on the display, and partly above or below it.
    func isCutByEdge(_ frame: CGRect) -> Bool { isOnDisplay(frame) && (frame.minY < display.minY || frame.maxY > display.maxY) }

    func isUnderBar(_ frame: CGRect) -> Bool { bars.contains { $0.intersects(frame) } }

    /// iOS's fade reaches a little beyond a bar. Above the tab bar it begins 23 points up, measured in the pictures of
    /// run 52880205005; under a title nobody has measured it, and 16 points have been enough.
    func isBesideBar(_ frame: CGRect) -> Bool {
        bars.contains { $0.insetBy(dx: 0, dy: $0.maxY >= display.maxY ? -24 : -16).intersects(frame) }
    }

    /// Texts and buttons that are on the display and under no bar.
    var textsInTheOpen: [Finding.Element] {
        let hasColours: [XCUIElement.ElementType] = [.staticText, .button, .textField]
        return found.filter { hasColours.contains($0.type) && isOnDisplay($0.frame) && !isUnderBar($0.frame) }
    }

    /// Less than 4 points of it are on the display, which is less than what a row or a line keeps free above its letters.
    private func isOnlyBegun(_ frame: CGRect) -> Bool { isCutByEdge(frame) && frame.intersection(display).height < 4 }

    var hasTextOnlyBegun: Bool { textsInTheOpen.contains { isOnlyBegun($0.frame) } }

    /// Whether the picture has 4.5 to 1 for every text that has more than begun. One that can't be measured counts as no.
    @MainActor
    var everyTextHasContrast: Bool {
        textsInTheOpen.allSatisfy { isOnlyBegun($0.frame) || (contrast(of: $0)?.ratio ?? 0) >= 4.5 }
    }

    /// What can be tapped and is smaller than the 44 points that Apple asks for, whether or not the audit says so.
    var smallControls: [Finding.Element] {
        let isRead: [XCUIElement.ElementType] = [.staticText, .image, .other]
        return found.filter { !isRead.contains($0.type) && ($0.frame.width < 44 || $0.frame.height < 44) }
    }

    /// The contrast by WCAG between the most common colour in this element's part of the picture and the one that
    /// differs most from it. A colour counts from a thousandth of the pixels, so a stray one doesn't. A strip at the top
    /// or the bottom that another text reaches into is left out: a field stands a few points into the line under it. Nil
    /// when more than half is gone or another text lies in the middle: then nobody can say whose colour was measured.
    @MainActor
    func contrast(of element: Finding.Element) -> MeasuredContrast? {
        var own = element.frame
        for other in found + inBars where isInTheWay(other, of: element, in: own) {
            let top = other.frame.maxY - own.minY, bottom = own.maxY - other.frame.minY
            // Asked before cutting: a text over the whole element would leave a height below zero, `CGRect.height` makes
            // that positive, and then a place beside the element is measured (run 53133133442: 1.2 to 1 for "Kaydet").
            guard own.height - min(top, bottom) >= element.frame.height / 2 else { return nil }
            if top < bottom { own.origin.y += top }
            own.size.height -= min(top, bottom)
        }
        return contrast(in: own).map { MeasuredContrast(ratio: $0, page: number) }
    }

    /// Whether another text stands in this place, which is the element's or what is left of it. Rows of a list touch, or
    /// overlap by less than a point; that doesn't count. Nor does a form's field around a line of its own row: iOS gives
    /// the field the frame of the whole row, and "= 120" stands in it, under the digits.
    private func isInTheWay(_ other: Finding.Element, of element: Finding.Element, in place: CGRect) -> Bool {
        let hasColours: [XCUIElement.ElementType] = [.staticText, .button, .textField]
        guard hasColours.contains(other.type), other.label != element.label, other.frame.insetBy(dx: 1, dy: 1).intersects(place) else { return false }
        return !(other.type == .textField && element.type == .staticText && other.frame.insetBy(dx: -1, dy: -1).contains(element.frame))
    }

    /// PROBE ONLY, never merge.
    @MainActor
    func probe() {
        print("PROBE \(place) bars \(bars.map(\.integral))")
        for one in found + inBars where isOnDisplay(one.frame) {
            print("PROBE \(place) \"\(one.label)\" type=\(one.type.rawValue) \(one.frame)")
        }
        for one in found where one.label.hasPrefix("= ") && isOnDisplay(one.frame) {
            let ratio = contrast(of: one).map { String(format: "%.1f", $0.ratio) } ?? "nil, in its place: \(whatIsInTheWay(of: one))"
            print("PROBE-LINE \(place) \(one.label) y=\(one.frame.minY) under=\(isUnderBar(one.frame)) beside=\(isBesideBar(one.frame)) ratio \(ratio)")
        }
    }

    /// For the log, when an element can't be measured: what stands in its place.
    func whatIsInTheWay(of element: Finding.Element) -> String {
        (found + inBars).filter { isInTheWay($0, of: element, in: element.frame) }
            .map { "\"\($0.label)\" type=\($0.type.rawValue) \($0.frame.integral)" }.joined(separator: ", ")
    }

    @MainActor
    private func contrast(in frame: CGRect) -> Double? {
        guard let image = picture.image.cgImage, display.width > 0 else { return nil }
        let scale = CGFloat(image.width) / display.width
        let area = CGRect(x: frame.minX * scale, y: frame.minY * scale, width: frame.width * scale, height: frame.height * scale)
            .integral.intersection(CGRect(x: 0, y: 0, width: image.width, height: image.height))
        guard !area.isEmpty, let part = image.cropping(to: area), let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        var pixels = [UInt32](repeating: 0, count: part.width * part.height)
        let isDrawn = pixels.withUnsafeMutableBytes { bytes in
            guard let context = CGContext(
                data: bytes.baseAddress, width: part.width, height: part.height, bitsPerComponent: 8, bytesPerRow: part.width * 4,
                space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
            ) else { return false }
            context.draw(part, in: CGRect(x: 0, y: 0, width: part.width, height: part.height))
            return true
        }
        guard isDrawn else { return nil }
        var counts: [UInt32: Int] = [:]
        for pixel in pixels { counts[pixel & 0xFFFFFF, default: 0] += 1 }
        guard let background = counts.max(by: { $0.value < $1.value })?.key else { return nil }
        let light = Self.luminance(background)
        return counts.filter { $0.value >= max(20, pixels.count / 1000) }.keys
            .map(Self.luminance).map { (max(light, $0) + 0.05) / (min(light, $0) + 0.05) }.max()
    }

    /// Relative luminance by WCAG; red is the lowest byte.
    private static func luminance(_ colour: UInt32) -> Double {
        func part(_ shift: UInt32) -> Double {
            let value = Double((colour >> shift) & 0xFF) / 255
            return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * part(0) + 0.7152 * part(8) + 0.0722 * part(16)
    }
}

private extension String {
    var isBlank: Bool { allSatisfy(\.isWhitespace) }
}

extension XCUIAccessibilityAuditType {
    static var names: [(XCUIAccessibilityAuditType, String)] {
        [
            (.contrast, "contrast"), (.elementDetection, "elementDetection"), (.hitRegion, "hitRegion"),
            (.sufficientElementDescription, "sufficientElementDescription"), (.dynamicType, "dynamicType"),
            (.textClipped, "textClipped"), (.trait, "trait"),
        ]
    }

    var name: String { Self.names.first { $0.0 == self }?.1 ?? "type \(rawValue)" }
}
