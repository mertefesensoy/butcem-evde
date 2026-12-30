import XCTest

/// A finding of the accessibility audit that the tests let through. All of them are in `all`, each with the
/// reason, so that a reviewer can disagree in one place. An exception is for a mistake of the audit or for
/// something iOS draws; a real finding is fixed instead.
struct AuditException {
    let type: XCUIAccessibilityAuditType
    /// Nil: on every screen.
    var screen: String?
    /// Exactly this label or identifier. Nil: any.
    var label: String?
    var identifier: String?
    let why: String

    static var all: [AuditException] {
        []
    }

    @MainActor
    func covers(_ issue: XCUIAccessibilityAuditIssue, on screen: Screen) -> Bool {
        type.contains(issue.auditType)
            && (self.screen == nil || self.screen == screen.name)
            && (label == nil || label == issue.element?.label)
            && (identifier == nil || identifier == issue.element?.identifier)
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
