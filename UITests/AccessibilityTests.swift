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
        // At the largest size there is nothing left to grow, and the colours are the same as at the normal one.
        let types = largestText ? XCUIAccessibilityAuditType.all.subtracting([.dynamicType, .contrast]) : .all
        for screen in try Screen.built() {
            XCTContext.runActivity(named: screen.name) { _ in
                let started = Date.now
                let app = XCUIApplication.open(screen, largestText: largestText)
                var picture = app.screenshot()
                // The audit sees only what is on the display, so it runs again after each swipe until nothing new comes.
                for page in 1...8 {
                    keep(picture, as: "\(screen.name)\(largestText ? "-xxl" : "")-page\(page)")
                    audit(app, "\(screen.name) \(largestText ? "largest text" : "normal text") page \(page)", screen, for: types)
                    app.swipeUp()
                    let next = app.screenshot()
                    if next.pngRepresentation == picture.pngRepresentation { break }
                    picture = next
                }
                print("AUDITED \(screen.name) largest=\(largestText) in \(Int(Date.now.timeIntervalSince(started))) s")
            }
        }
    }

    /// The audit gives up after about 15 seconds, and a busy machine needs longer for a full page (run
    /// 52682546320). Then every type runs alone. One that doesn't finish even so is a failure: nobody has looked.
    @MainActor
    private func audit(_ app: XCUIApplication, _ place: String, _ screen: Screen, for types: XCUIAccessibilityAuditType) {
        var reported: Set<String> = []
        func run(_ types: XCUIAccessibilityAuditType) throws {
            try app.performAccessibilityAudit(for: types) { issue in
                self.report(issue, place, screen, &reported)
                return true // reported here, with the screen's name
            }
        }
        do {
            try run(types)
        } catch {
            print("AUDIT again, one type at a time: \(place): \(error.localizedDescription)")
            for (type, name) in XCUIAccessibilityAuditType.names where types.contains(type) {
                do { try run(type) } catch { XCTFail("\(place): the audit for \(name) didn't finish: \(error.localizedDescription)") }
            }
        }
    }

    @MainActor
    private func report(_ issue: XCUIAccessibilityAuditIssue, _ place: String, _ screen: Screen, _ reported: inout Set<String>) {
        let what = "\(place): \(issue.compactDescription) [\(issue.auditType.name)] "
            + "\(issue.element.map { "\"\($0.label)\" id=\($0.identifier) type=\($0.elementType.rawValue) \($0.frame)" } ?? "no element")"
        guard reported.insert(what).inserted else { return }
        if let exception = AuditException.all.first(where: { $0.covers(issue, on: screen) }) {
            print("AUDIT accepted: \(what): \(exception.why)")
        } else {
            print("AUDIT failed: \(what)")
            XCTFail("\(what). \(issue.detailedDescription)")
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
