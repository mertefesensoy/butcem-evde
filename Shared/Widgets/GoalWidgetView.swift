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
                    Text("Hedef").font(.headline).shrinksInWidget(.headline)
                    Text(verbatim: percentage).font(.title3.bold()).shrinksInWidget(.title3).monospacedDigit().lineLimit(1)
                }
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

    /// First the bowl gives up height, then the last line goes, then the name. The percentage always stays.
    private func small(_ snapshot: WidgetSnapshot, _ percentage: String, left: String, isLocked: Bool) -> some View {
        func page(bowl: CGFloat, name: Bool, left showsLeft: Bool) -> some View {
            VStack(alignment: .leading, spacing: 2) {
                Bowl(level: snapshot.goalLevel.fraction).frame(width: bowl, height: bowl)
                Spacer(minLength: Space.tight)
                Text(verbatim: percentage).asWidgetFigure()
                if name { Text(verbatim: snapshot.goalName).font(.subheadline).lineLimit(1).isPrivate() }
                if showsLeft { whole(left).isPrivate() }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        return Group {
            if isLocked {
                page(bowl: 64, name: false, left: false)
            } else {
                let isNamed = !snapshot.goalName.isEmpty
                ViewThatFits(in: .vertical) {
                    page(bowl: 64, name: isNamed, left: true)
                    page(bowl: 48, name: isNamed, left: true)
                    page(bowl: 36, name: isNamed, left: true)
                    page(bowl: 64, name: isNamed, left: false)
                    page(bowl: 48, name: isNamed, left: false)
                    page(bowl: 36, name: isNamed, left: false)
                    page(bowl: 64, name: false, left: false)
                    page(bowl: 48, name: false, left: false)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: isLocked || snapshot.goalName.isEmpty
            ? "\(String(localized: "Hedef")), \(percentage)"
            : "\(snapshot.goalName), \(percentage), \(left.spoken)"))
    }

    /// "504.700 TL kaldı", whole or not at all: without its last word it would read like the amount saved.
    private func whole(_ line: String) -> some View {
        let text = Text(verbatim: line).quiet().lineLimit(1)
        return ViewThatFits(in: .horizontal) {
            text.font(.footnote)
            text.font(.footnote).dynamicTypeSize(...DynamicTypeSize.xLarge)
            text.font(.footnote).dynamicTypeSize(...DynamicTypeSize.large)
            text.font(.caption2).dynamicTypeSize(...DynamicTypeSize.large)
            Color.clear.frame(width: 0, height: 0)
        }
    }
}
