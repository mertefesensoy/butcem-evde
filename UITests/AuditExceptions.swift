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
            AuditException(why: "it lies under a bar or the keyboard of iOS, and the audit measures it through the glass") { finding, page in
                guard finding.type == .contrast else { return false }
                guard let element = finding.element else { return !page.textsUnderBars.isEmpty }
                return !page.isInBar(element.frame) && page.isUnderBar(element.frame)
            },
            // Measured in light and dark: "Vazgeç" and "Kaydet" 20.3 and 13.9 to 1 (pictures of run 52687650605),
            // "Ayrıntılar" 7.5 and 6.5 to 1. On top of that, the page's own picture has to say so each time.
            AuditException(why: "a button on the navigation bar's glass with 20.3 to 1, or 7.5 for Ayrıntılar; WCAG asks for 4.5") { finding, page in
                guard finding.type == .contrast, let button = finding.element, button.type == .button, page.isInBar(button.frame),
                      let contrast = page.contrast(in: button.frame) else { return false }
                return ["Vazgeç", "Kaydet", "Ayrıntılar"].contains(button.label) && contrast >= 4.5
            },
            AuditException(why: "iOS draws the buttons of a navigation bar and limits how far they grow") { finding, page in
                finding.type == .dynamicType && finding.element.map { $0.type == .button && page.isInBar($0.frame) } == true
            },
            // Hidden in TwelveMonthsChart and YearComparison: the legend, the hint and the axis; the names and years.
            AuditException(why: "beside the chart and in the year table, texts are hidden from VoiceOver because each bar and each amount says its month or year and its name itself") { finding, page in
                finding.type == .elementDetection && finding.element == nil && page.screen.name == "ozet"
                    && page.texts.contains { $0.contains("Son 12 ayın geliri, gideri ve yatırımı") }
            },
            AuditException(why: "a month's value in the chart, for VoiceOver; nobody has to hit it") { finding, page in
                let months = ["Oca", "Şub", "Mar", "Nis", "May", "Haz", "Tem", "Ağu", "Eyl", "Eki", "Kas", "Ara"]
                return finding.type == .hitRegion && page.screen.name == "ozet"
                    && finding.element.map { $0.type == .other && months.contains($0.label) } == true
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

/// What was on the display when the audit looked at it.
struct AuditedPage {
    let screen: Screen
    let number: Int
    let place: String
    let picture: XCUIScreenshot
    /// Every text with its place.
    private(set) var texts: [String] = []
    /// Those that lie at least partly under a bar or the keyboard and aren't part of it.
    private(set) var textsUnderBars: [String] = []
    /// The greatest height of each labelled element, by `Finding.Element.name`.
    private(set) var heights: [String: CGFloat] = [:]
    /// Navigation bars, tab bars and the keyboard.
    private var bars: [CGRect] = []
    private var display: CGRect = .zero

    /// A list still glides or springs back after a swipe, and an audit then measures a text where it no longer
    /// is. So this waits until two looks in a row see the same.
    @MainActor
    static func atRest(_ app: XCUIApplication, _ screen: Screen, number: Int, size: String) -> AuditedPage {
        var page = AuditedPage(app, screen, number: number, size: size)
        for _ in 1...10 {
            let next = AuditedPage(app, screen, number: number, size: size)
            if next.texts == page.texts { return next }
            page = next
        }
        print("AUDIT \(page.place): never at rest")
        return page
    }

    @MainActor
    private init(_ app: XCUIApplication, _ screen: Screen, number: Int, size: String) {
        self.screen = screen
        self.number = number
        place = "\(screen.name) \(size) page \(number)"
        var bars: [CGRect] = [], found: [(label: String, frame: CGRect)] = [], heights: [String: CGFloat] = [:]
        func walk(_ element: any XCUIElementSnapshot) {
            if [.tabBar, .navigationBar, .keyboard].contains(element.elementType) {
                bars.append(element.frame)
                return
            }
            if !element.label.isEmpty, element.identifier != "ready" {
                let name = Finding.Element(label: element.label, type: element.elementType, frame: element.frame).name
                heights[name] = max(heights[name] ?? 0, element.frame.height)
                if element.children.isEmpty { found.append((element.label, element.frame)) }
            }
            for child in element.children { walk(child) }
        }
        do {
            let whole = try app.snapshot()
            display = whole.frame
            walk(whole)
        } catch {
            XCTFail("\(place): the display couldn't be read: \(error.localizedDescription)")
        }
        picture = app.screenshot()
        self.bars = bars
        self.heights = heights
        texts = found.map { "\"\($0.label)\" \($0.frame.integral)" }
        textsUnderBars = found.filter { isUnderBar($0.frame) }.map { $0.label }
    }

    func isInBar(_ frame: CGRect) -> Bool { bars.contains { $0.contains(frame) } }

    /// Under a bar, or between it and the edge of the display, where iOS fades what scrolls by.
    func isUnderBar(_ frame: CGRect) -> Bool {
        bars.contains { bar in
            frame.maxX > bar.minX && frame.minX < bar.maxX
                && (bar.midY < display.midY ? frame.minY < bar.maxY : frame.maxY > bar.minY)
        }
    }

    /// The contrast by WCAG between the most common colour in this part of the picture and the one that
    /// differs most from it. A colour counts from a thousandth of the pixels, so a stray one doesn't.
    @MainActor
    func contrast(in frame: CGRect) -> Double? {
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
