import MoneyCore
import SwiftUI
import UIKit
import WidgetKit

// The widgets' views are in Shared so that a DEBUG build can show them inside the app: a simulator can't be
// told to put a widget on its Home Screen, and pictures are how they are checked (App/Debug/WidgetGallery).

/// What a widget draws on one day. The days when an instalment comes due have an entry of their own, because
/// it counts as paid on its day (FR-DBT-001), and so have the days of records that are dated ahead (FR-CSH-001).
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

    /// Today, every day a figure changes by itself, and the day after the last one that the snapshot knows.
    static func timeline(for snapshot: WidgetSnapshot?, from now: Date = .now) -> [SnapshotEntry] {
        let today = Day(now), first = SnapshotEntry(day: today, snapshot: snapshot, date: now)
        guard let snapshot, today <= snapshot.lastDay else { return [first] }
        let days = Set(snapshot.nextPayments(on: today).map(\.day) + snapshot.cashDays(after: today)).union([snapshot.lastDay.adding(days: 1)])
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

/// How large a widget's texts get. iOS gives widgets every text size up to AX5, and on the smallest iPhone a small
/// widget is 116 points wide inside, 109 with a zoomed display (WidgetTextTests).
enum WidgetText {
    /// For the one figure of a widget. A larger one would only be shrunk again to fit the width.
    static let largestFigure = DynamicTypeSize.accessibility1
    static let smallestFigureScale: CGFloat = 0.3
    /// For short lines that shrink when they have to.
    static let largestLine = DynamicTypeSize.xxxLarge
    /// For sentences: a word that is wider than the line isn't shrunk, it is broken.
    static let largestSentence = DynamicTypeSize.xLarge
    /// Apple's smallest text in a widget. Whatever doesn't fit even so gives way to something shorter.
    static let smallest: CGFloat = 11

    /// How far a text of this style may shrink at this text size.
    @MainActor static func smallestScale(of style: UIFont.TextStyle, at size: DynamicTypeSize) -> CGFloat {
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(size))
        return min(1, smallest / UIFont.preferredFont(forTextStyle: style, compatibleWith: traits).pointSize)
    }
}

private struct ShrinksInWidget: ViewModifier {
    let style: UIFont.TextStyle
    @Environment(\.dynamicTypeSize) private var typeSize

    func body(content: Content) -> some View { content.minimumScaleFactor(WidgetText.smallestScale(of: style, at: typeSize)) }
}

/// One sentence instead of figures.
struct WidgetMessage: View {
    private let text: LocalizedStringKey
    init(_ text: LocalizedStringKey) { self.text = text }

    var body: some View {
        Text(text)
            .font(.subheadline)
            .shrinksInWidget(.subheadline)
            .dynamicTypeSize(...WidgetText.largestSentence)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

extension View {
    /// An amount or a name: iOS hides it when the person turned off access on the locked phone.
    func isPrivate() -> some View { privacySensitive() }

    /// Shrinks to 11 points at most, for a text of this style. A limit on the text size belongs around it.
    func shrinksInWidget(_ style: UIFont.TextStyle) -> some View { modifier(ShrinksInWidget(style: style)) }

    /// The one figure of a widget: on one line, however long it is and however large the text. The only text that may
    /// go under 11 points, because an amount without its end is a wrong one. That takes more than ten billion lira.
    func asWidgetFigure() -> some View {
        font(.title2.bold())
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(WidgetText.smallestFigureScale)
            .dynamicTypeSize(...WidgetText.largestFigure)
            .widgetAccentable()
    }
}
