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
        for screen in try Screen.built() {
            try XCTContext.runActivity(named: screen.name) { _ in
                let started = Date.now
                let app = XCUIApplication.open(screen, largestText: largestText)
                var picture = app.screenshot()
                // The audit sees only what is on the display, so it runs again after each swipe until nothing new comes.
                for page in 1...8 {
                    keep(picture, as: "\(screen.name)\(largestText ? "-xxl" : "")-page\(page)")
                    try audit(app, "\(screen.name) \(largestText ? "largest text" : "normal text") page \(page)", screen)
                    app.swipeUp()
                    let next = app.screenshot()
                    if next.pngRepresentation == picture.pngRepresentation { break }
                    picture = next
                }
                print("AUDITED \(screen.name) largest=\(largestText) in \(Int(Date.now.timeIntervalSince(started))) s")
            }
        }
    }

    @MainActor
    private func audit(_ app: XCUIApplication, _ place: String, _ screen: Screen) throws {
        try app.performAccessibilityAudit { issue in
            let element = issue.element
            let what = "\(place): \(issue.compactDescription) [\(issue.auditType.name)] "
                + "\(element.map { "\"\($0.label)\" id=\($0.identifier) type=\($0.elementType.rawValue) \($0.frame)" } ?? "no element")"
            if let exception = AuditException.all.first(where: { $0.covers(issue, on: screen) }) {
                print("AUDIT accepted: \(what): \(exception.why)")
            } else {
                print("AUDIT failed: \(what)")
                XCTFail("\(what). \(issue.detailedDescription)")
            }
            return true // reported above, with the screen's name
        }
    }

    @MainActor
    private func keep(_ picture: XCUIScreenshot, as name: String) {
        let attachment = XCTAttachment(screenshot: picture)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
