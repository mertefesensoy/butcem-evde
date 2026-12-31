#if DEBUG
import MoneyCore
import SwiftUI
import WidgetKit

/// Every widget with the sample's figures, open and locked, at the sizes of a small iPhone. Beside them the worst
/// case: the largest text on the smallest iPhone, with twelve million lira. Only for pictures (`-sheet araclar`):
/// it shows the layout and the texts, not how iOS tints or places a widget. Drawn at 68%, because a picture holds
/// one screen and the widgets are 1050 points high together.
struct WidgetGallery: View {
    private static let scale: CGFloat = 0.68
    private let entry: SnapshotEntry
    private let millions: SnapshotEntry
    private let hiddenByApp: SnapshotEntry
    private let missing: SnapshotEntry

    init() {
        let day = LaunchOptions.current.today.flatMap { Day($0) } ?? Day(.now)
        // 214.400 becomes 12.214.400 TL, and 12.504.700 TL are left to the goal.
        var rich = Ledger.sample(today: day, language: .ofApp)
        var account = AssetEdit()
        account.kind = .cash
        account.quantity = 12_000_000
        rich.assets.append(Asset(account, today: day))
        rich.goal.price = 12_900_000
        entry = .preview(on: day)
        millions = SnapshotEntry(day: day, snapshot: WidgetSnapshot(rich, today: day))
        hiddenByApp = SnapshotEntry(day: day, snapshot: WidgetSnapshot(rich, today: day, hidesAmounts: true))
        missing = SnapshotEntry(day: day, snapshot: nil)
    }

    var body: some View {
        ScrollView {
            // Scaling doesn't change the layout, and unscaled the widgets are wider than the screen.
            Color.clear
                .frame(height: 1050 * Self.scale)
                .overlay(alignment: .topLeading) {
                    widgets.padding(16).fixedSize().scaleEffect(Self.scale, anchor: .topLeading)
                }
        }
        .background(Color(.systemGroupedBackground))
        .ready(.widgets)
    }

    private var widgets: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 16) {
                pair { GoalWidgetView(entry: entry, family: .systemSmall) }
                pair(margin: 0) { NetWorthWidgetView(entry: entry) }
                pair { PaymentsWidgetView(entry: entry, family: .systemSmall) }
                card(338, 158) { PaymentsWidgetView(entry: entry, family: .systemMedium) }
                largest(width: 321) { PaymentsWidgetView(entry: millions, family: .systemMedium) }
                HStack(alignment: .top, spacing: 16) {
                    card(158, 158, margin: 0) { NetWorthWidgetView(entry: hiddenByApp) }
                    largest { GoalWidgetView(entry: missing, family: .systemSmall) }
                }
            }
            VStack(alignment: .leading, spacing: 16) {
                GoalWidgetView(entry: entry, family: .accessoryCircular).frame(width: 76, height: 76)
                GoalWidgetView(entry: entry, family: .accessoryRectangular).frame(width: 172, height: 76)
                PaymentsWidgetView(entry: entry, family: .accessoryRectangular).frame(width: 172, height: 76)
                largest(margin: 0) { NetWorthWidgetView(entry: millions) }
                largest { GoalWidgetView(entry: millions, family: .systemSmall) }
                largest { PaymentsWidgetView(entry: millions, family: .systemSmall) }
                largest(margin: 0) { NetWorthWidgetView(entry: hiddenByApp) }
            }
        }
    }

    private func pair(margin: CGFloat = 16, @ViewBuilder _ widget: () -> some View) -> some View {
        let content = widget()
        return HStack(spacing: 16) {
            card(158, 158, margin: margin) { content }
            card(158, 158, margin: margin) { content.environment(\.redactionReasons, .privacy) }
        }
    }

    /// The largest text that iOS gives a widget, at the size widgets have on an iPhone SE.
    private func largest(width: CGFloat = 148, margin: CGFloat = 16, @ViewBuilder _ widget: () -> some View) -> some View {
        let content = widget()
        return card(width, 148, margin: margin) { content.dynamicTypeSize(.accessibility5) }
    }

    private func card(_ width: CGFloat, _ height: CGFloat, margin: CGFloat = 16, @ViewBuilder _ widget: () -> some View) -> some View {
        widget()
            .padding(margin)
            .frame(width: width, height: height)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 22))
    }
}
#endif
