#if DEBUG
import MoneyCore
import SwiftUI
import WidgetKit

/// Every widget with the sample's figures, open and locked, at the sizes of a small iPhone. Only for pictures
/// (`-sheet araclar`): it shows the layout and the texts, not how iOS tints or places a widget. Drawn at 68%,
/// because a picture holds one screen and the widgets are 1070 points high together.
struct WidgetGallery: View {
    private let entry = SnapshotEntry.preview(on: LaunchOptions.current.today.flatMap { Day($0) } ?? Day(.now))

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                pair { GoalWidgetView(entry: entry, family: .systemSmall) }
                pair { NetWorthWidgetView(entry: entry) }
                pair { PaymentsWidgetView(entry: entry, family: .systemSmall) }
                card(width: 338) { PaymentsWidgetView(entry: entry, family: .systemMedium) }
                HStack(spacing: 24) {
                    GoalWidgetView(entry: entry, family: .accessoryCircular).frame(width: 76, height: 76)
                    GoalWidgetView(entry: entry, family: .accessoryRectangular).frame(width: 172, height: 76)
                }
                PaymentsWidgetView(entry: entry, family: .accessoryRectangular).frame(width: 172, height: 76)
                pair { GoalWidgetView(entry: SnapshotEntry(day: entry.day, snapshot: nil), family: .systemSmall) }
            }
            .padding(16)
            .scaleEffect(0.68, anchor: .topLeading)
        }
        .background(Color(.systemGroupedBackground))
        .ready(.widgets)
    }

    private func pair(@ViewBuilder _ widget: () -> some View) -> some View {
        let content = widget()
        return HStack(spacing: 16) {
            card(width: 158) { content }
            card(width: 158) { content.environment(\.redactionReasons, .privacy) }
        }
    }

    private func card(width: CGFloat, @ViewBuilder _ widget: () -> some View) -> some View {
        widget()
            .padding(16)
            .frame(width: width, height: 158)
            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 22))
            // Widgets stop growing here too: iOS limits their text size.
            .dynamicTypeSize(...DynamicTypeSize.accessibility3)
    }
}
#endif
