import MoneyCore
import SwiftUI
import WidgetKit

/// How full the lake is, as a bowl (FR-LAK-003). The Lock Screen sizes never have an amount or a name.
struct GoalWidgetView: View {
    let entry: SnapshotEntry
    let family: WidgetFamily
    @Environment(\.redactionReasons) private var redaction

    var body: some View {
        if let snapshot = entry.snapshot {
            if snapshot.isGoalSet { goal(snapshot) } else { WidgetMessage("Henüz hedef yok") }
        } else {
            WidgetMessage("Güncellemek için uygulamayı aç")
        }
    }

    @ViewBuilder private func goal(_ snapshot: WidgetSnapshot) -> some View {
        let format = NumberFormat(language: .ofApp), level = snapshot.goalLevel
        let percentage = format.progress(level)
        switch family {
        case .accessoryCircular:
            Bowl(level: level.fraction)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("Hedef \(percentage)"))
        case .accessoryRectangular:
            HStack(spacing: Space.small) {
                Bowl(level: level.fraction)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Hedef").font(.headline)
                    Text(verbatim: percentage).font(.title3.bold()).monospacedDigit()
                }
                .minimumScaleFactor(0.6)
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Hedef \(percentage)"))
        case .accessoryInline:
            Text("Hedef \(percentage)")
        default:
            small(snapshot, percentage, left: left(snapshot, format), isLocked: snapshot.hidesAmounts || redaction.contains(.privacy))
        }
    }

    private func left(_ snapshot: WidgetSnapshot, _ format: NumberFormat) -> String {
        if snapshot.goalLevel.isFull { return String(localized: "Göl doldu") }
        return String(localized: "\(format.lira(snapshot.goalRemaining ?? 0)) kaldı")
    }

    /// The last line goes first when the text is large, then the name. The percentage always stays.
    private func small(_ snapshot: WidgetSnapshot, _ percentage: String, left: String, isLocked: Bool) -> some View {
        func page(name: Bool, left showsLeft: Bool) -> some View {
            VStack(alignment: .leading, spacing: 2) {
                Bowl(level: snapshot.goalLevel.fraction).frame(width: 64, height: 64)
                Spacer(minLength: Space.tight)
                Text(verbatim: percentage).font(.title2.bold()).monospacedDigit().widgetAccentable()
                if name { Text(verbatim: snapshot.goalName).font(.subheadline).lineLimit(1).isPrivate() }
                if showsLeft { Text(verbatim: left).quiet().font(.footnote).lineLimit(1).isPrivate() }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        return Group {
            if isLocked {
                page(name: false, left: false)
            } else {
                ViewThatFits(in: .vertical) {
                    page(name: !snapshot.goalName.isEmpty, left: true)
                    page(name: !snapshot.goalName.isEmpty, left: false)
                    page(name: false, left: false)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: isLocked || snapshot.goalName.isEmpty
            ? "\(String(localized: "Hedef")), \(percentage)"
            : "\(snapshot.goalName), \(percentage), \(left.spoken)"))
    }
}
