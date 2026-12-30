import XCTest

/// A finding of the accessibility audit that the tests let through. All of them are in `all`, each with the
/// reason, so that a reviewer can disagree in one place. An exception is for a mistake of the audit or for
/// something iOS draws; a real finding is fixed instead.
struct AuditException {
    let why: String
    let covers: @MainActor (XCUIAccessibilityAuditIssue, AuditedPage) -> Bool

    static var all: [AuditException] {
        [
            AuditException(why: "the audit measures a text through iOS's glass bar that lies over it") { issue, page in
                issue.auditType == .contrast && issue.element == nil && !page.textsUnderBars.isEmpty
            },
            AuditException(why: "a month's value in the chart, for VoiceOver; nobody has to hit it") { issue, page in
                let months = ["Oca", "Şub", "Mar", "Nis", "May", "Haz", "Tem", "Ağu", "Eyl", "Eki", "Kas", "Ara"]
                return issue.auditType == .hitRegion && page.screen.name == "ozet"
                    && issue.element.map { $0.elementType == .other && months.contains($0.label) } == true
            },
            AuditException(why: "this section header does grow: compare ozet-page1 with ozet-xxl-page2 in the pages") { issue, page in
                issue.auditType == .dynamicType && page.screen.name == "ozet" && issue.element?.label == "Nelerden oluşuyor?"
            },
        ]
    }
}

/// What was on the display when the audit looked at it.
struct AuditedPage {
    let place: String
    let screen: Screen
    /// Labels that lie at least partly under a tab bar or navigation bar and aren't part of it.
    private(set) var textsUnderBars: [String] = []
    /// Every label with its place, for a finding that names no element.
    private(set) var texts: [String] = []

    /// When the display can't be read, both lists stay empty, so no exception applies that needs them.
    @MainActor
    init(_ app: XCUIApplication, place: String, screen: Screen) {
        self.place = place
        self.screen = screen
        var bars: [CGRect] = [], found: [(label: String, frame: CGRect)] = []
        func walk(_ element: any XCUIElementSnapshot) {
            if element.elementType == .tabBar || element.elementType == .navigationBar {
                bars.append(element.frame)
                return
            }
            if element.children.isEmpty, !element.label.isEmpty, element.identifier != "ready" {
                found.append((element.label, element.frame))
            }
            for child in element.children { walk(child) }
        }
        if let display = try? app.snapshot() { walk(display) }
        texts = found.map { "\"\($0.label)\" \($0.frame.integral)" }
        textsUnderBars = found.filter { text in bars.contains { $0.intersects(text.frame) } }.map { $0.label }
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
