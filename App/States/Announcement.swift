import SwiftUI

/// What VoiceOver says by itself, because something appeared away from where the person is.
enum Announcement {
    /// Before whatever else VoiceOver wants to say now: the keyboard moves at the same moment, or a question of iOS closes.
    @MainActor static func first(_ message: String) {
        var announcement = AttributedString(message)
        announcement.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(announcement).post()
    }
}
