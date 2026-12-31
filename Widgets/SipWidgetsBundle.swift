import MoneyCore
import SwiftUI
import WidgetKit

@main
struct SipWidgetsBundle: WidgetBundle {
    var body: some Widget {
        GoalWidget()
        NetWorthWidget()
        PaymentsWidget()
    }
}

/// Reads the snapshot the app wrote. The app asks for a new timeline whenever a figure changes, so nothing is
/// fetched and nothing is scheduled beyond the days when an instalment comes due.
struct SnapshotProvider: TimelineProvider {
    func placeholder(in context: Context) -> SnapshotEntry { .preview() }

    func getSnapshot(in context: Context, completion: @escaping (SnapshotEntry) -> Void) {
        completion(context.isPreview ? .preview() : SnapshotEntry(day: Day(.now), snapshot: read(), date: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SnapshotEntry>) -> Void) {
        completion(Timeline(entries: SnapshotEntry.timeline(for: read()), policy: .never))
    }

    private func read() -> WidgetSnapshot? { AppGroup.container.flatMap { WidgetSnapshot.read(from: $0) } }
}

struct GoalWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "goal", provider: SnapshotProvider()) { entry in
            InFamily { GoalWidgetView(entry: entry, family: $0) }.widgetURL(WidgetLink.url("hedef"))
        }
        .configurationDisplayName("Hedef")
        .description("Hedefinin ne kadarının tamam olduğunu gör.")
        .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct NetWorthWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "net-worth", provider: SnapshotProvider()) { entry in
            InFamily { _ in NetWorthWidgetView(entry: entry) }.widgetURL(WidgetLink.url("ozet"))
        }
        .configurationDisplayName("Net varlık")
        .description("Net varlığını gör.")
        .supportedFamilies([.systemSmall])
        // The lake reaches the edges.
        .contentMarginsDisabled()
    }
}

struct PaymentsWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "payments", provider: SnapshotProvider()) { entry in
            InFamily { PaymentsWidgetView(entry: entry, family: $0) }.widgetURL(WidgetLink.url("borc"))
        }
        .configurationDisplayName("Taksitler")
        .description("Sıradaki taksitlerini ve ödeme gününü gör.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}

/// Hands a view the size it is drawn in, on the system's background.
private struct InFamily<Content: View>: View {
    @ViewBuilder let content: (WidgetFamily) -> Content
    @Environment(\.widgetFamily) private var family

    var body: some View { content(family).containerBackground(.background, for: .widget) }
}
