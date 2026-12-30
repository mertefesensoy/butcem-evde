import SwiftUI
import WidgetKit

@main
struct SipWidgetsBundle: WidgetBundle {
    var body: some Widget {
        GoalWidget()
    }
}

struct GoalEntry: TimelineEntry {
    let date: Date
}

struct GoalProvider: TimelineProvider {
    func placeholder(in context: Context) -> GoalEntry { GoalEntry(date: .now) }
    func getSnapshot(in context: Context, completion: @escaping (GoalEntry) -> Void) { completion(GoalEntry(date: .now)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<GoalEntry>) -> Void) {
        completion(Timeline(entries: [GoalEntry(date: .now)], policy: .never))
    }
}

struct GoalWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "goal", provider: GoalProvider()) { _ in
            Text("Hedef").containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("Hedef")
        .supportedFamilies([.systemSmall])
    }
}
