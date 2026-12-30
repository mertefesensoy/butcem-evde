import MoneyCore
import SwiftUI
import WidgetKit

// The widgets' views are in Shared so that a DEBUG build can show them inside the app: a simulator can't be
// told to put a widget on its Home Screen, and pictures are how they are checked (App/Debug/WidgetGallery).

/// What a widget draws on one day. The days when an instalment comes due have an entry of their own, because
/// it counts as paid on its day (FR-DBT-001).
struct SnapshotEntry: TimelineEntry {
    let date: Date
    let day: Day
    /// Nil when the app has never written one, or not for so long that the figures no longer hold.
    let snapshot: WidgetSnapshot?

    init(day: Day, snapshot: WidgetSnapshot?, date: Date? = nil) {
        self.day = day
        self.date = date ?? Calendar.current.startOfDay(for: day.date())
        self.snapshot = snapshot.flatMap { day <= $0.lastDay ? $0 : nil }
    }

    /// Today, every day an instalment comes due, and the day after the last one that the snapshot knows.
    static func timeline(for snapshot: WidgetSnapshot?, from now: Date = .now) -> [SnapshotEntry] {
        let today = Day(now), first = SnapshotEntry(day: today, snapshot: snapshot, date: now)
        guard let snapshot, today <= snapshot.lastDay else { return [first] }
        let days = Set(snapshot.nextPayments(on: today).map(\.day)).union([snapshot.lastDay.adding(days: 1)])
        return [first] + days.sorted().map { SnapshotEntry(day: $0, snapshot: snapshot) }
    }

    /// The gallery's preview: invented numbers, never the person's.
    static func preview(on day: Day = Day(.now)) -> SnapshotEntry {
        SnapshotEntry(day: day, snapshot: WidgetSnapshot(.sample(today: day, language: .ofApp), today: day))
    }
}

/// Which tab a widget opens. The app reads the word with `onOpenURL`; it is never shown.
enum WidgetLink {
    static func url(_ tab: String) -> URL? { URL(string: "sip:\(tab)") }
    static func tab(in url: URL) -> String? { url.scheme == "sip" ? url.absoluteString.split(separator: ":").last.map(String.init) : nil }
}

/// One sentence instead of figures.
struct WidgetMessage: View {
    private let text: LocalizedStringKey
    init(_ text: LocalizedStringKey) { self.text = text }

    var body: some View {
        Text(text)
            .font(.subheadline)
            .minimumScaleFactor(0.6)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

extension View {
    /// An amount or a name: iOS hides it when the person turned off access on the locked phone.
    func isPrivate() -> some View { privacySensitive() }
}
