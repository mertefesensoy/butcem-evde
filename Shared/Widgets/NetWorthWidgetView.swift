import MoneyCore
import SwiftUI
import WidgetKit

/// Net worth on the day of the entry, as the lake card of Özet: water is what is owned free of debt, sky is what is
/// missing. No
/// bowl: nothing here is ever "done". It reaches the widget's edges, so its configuration turns iOS's margins off.
///
/// iOS draws a widget in one colour on a tinted Home Screen and without its background in StandBy. There it is text.
struct NetWorthWidgetView: View {
    let entry: SnapshotEntry
    @Environment(\.redactionReasons) private var redaction
    @Environment(\.widgetRenderingMode) private var renderingMode
    @Environment(\.showsWidgetContainerBackground) private var hasBackground

    /// iOS's own margin of a small widget.
    private static let margin: CGFloat = 16
    private static let room = ClearOfTheWaterline.Room(edge: margin, between: Space.small, clearance: Space.tight)

    var body: some View {
        if renderingMode == .fullColor, hasBackground, let snapshot = entry.snapshot, !snapshot.isEmpty,
           !redaction.contains(.privacy), let amount = snapshot.netWorth(on: entry.day), let level = snapshot.lake(on: entry.day)?.level {
            lake(amount, level: level.fraction, missing: Missing(snapshot, on: entry.day), isPartial: snapshot.isDollarRateMissing)
        } else {
            words.padding(Self.margin)
        }
    }

    /// The line in the sky. Money in hand below zero comes first, because that is what has to be put right, and there is
    /// room for one line; Özet has both.
    struct Missing: Equatable {
        let name: String
        /// When the name doesn't fit beside its amount.
        let shortName: String
        let amount: Decimal

        /// Nil when nothing is missing.
        init?(_ snapshot: WidgetSnapshot, on day: Day) {
            if let shortfall = snapshot.shortfall(on: day), shortfall > 0 {
                name = String(localized: "Eldeki para")
                shortName = name
                amount = -shortfall
            } else if let debt = snapshot.remainingDebt(on: day), debt > 0 {
                name = String(localized: "Kalan borç")
                shortName = String(localized: "Borç")
                amount = debt
            } else {
                return nil
            }
        }
    }

    /// A figure under its name. A long figure gets smaller until it fits, and then its name is the smaller kind too:
    /// otherwise "Net varlık" stood larger over 12.214.400 TL than the amount itself.
    private static func named(_ name: some View, spacing: CGFloat, @ViewBuilder figure: () -> some View) -> some View {
        let amount = figure()
        let title = name.lineLimit(1)
        return ViewThatFits(in: .horizontal) {
            VStack(alignment: .leading, spacing: spacing) {
                title.font(.subheadline).shrinksInWidget(.subheadline).dynamicTypeSize(...WidgetText.largestLine)
                amount
            }
            VStack(alignment: .leading, spacing: spacing) {
                title.font(.caption2).shrinksInWidget(.caption2).dynamicTypeSize(...DynamicTypeSize.xLarge)
                amount
            }
        }
    }

    /// The debt stands in one line, so that a small widget has room for it beside the surface. Where the surface would
    /// cut through a text even so, the debt goes: Özet has it.
    private func lake(_ amount: Decimal, level: Double, missing: Missing?, isPartial: Bool) -> some View {
        let format = NumberFormat(language: .ofApp)
        func line(_ name: KeyPath<Missing, String>) -> some View {
            HStack(alignment: .firstTextBaseline, spacing: Space.tight) {
                if let missing {
                    Text(verbatim: missing[keyPath: name])
                    Text(verbatim: format.lira(missing.amount)).fontWeight(.semibold).monospacedDigit()
                        .accessibilityLabel(Text(verbatim: format.lira(missing.amount).spoken))
                        .isPrivate()
                } else {
                    Text("Borç yok")
                }
            }
        }
        // Smaller, then shorter, then not at all: nothing under 11 points, and no amount without its end.
        let debt = ViewThatFits(in: .horizontal) {
            line(\.name).font(.caption)
            line(\.name).font(.caption2).dynamicTypeSize(...DynamicTypeSize.large)
            line(\.shortName).font(.caption2).dynamicTypeSize(...DynamicTypeSize.large)
            Color.clear.frame(width: 0, height: 0)
        }
        let figure = Self.named(isPartial ? Text("Net varlık, eksik") : Text("Net varlık"), spacing: 0) {
            Text(verbatim: format.lira(amount)).asWidgetFigure()
                .accessibilityLabel(Text(verbatim: format.lira(amount).spoken))
                .isPrivate()
        }
        return Lake(level: level, hasShore: true) {
            ViewThatFits(in: .vertical) {
                ClearOfTheWaterline(level: level, least: 0, fills: true, room: Self.room) {
                    debt
                    figure
                }
                figure.padding(Self.margin).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            }
            .lineLimit(1)
            .dynamicTypeSize(...WidgetText.largestLine)
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var words: some View {
        if let snapshot = entry.snapshot {
            if snapshot.isEmpty {
                WidgetMessage("Henüz kayıt yok")
            } else if !redaction.contains(.privacy), let amount = snapshot.netWorth(on: entry.day) {
                open(amount, missing: Missing(snapshot, on: entry.day), isPartial: snapshot.isDollarRateMissing)
            } else {
                hidden(Self.whyHidden(byApp: snapshot.hidesAmounts))
            }
        } else {
            WidgetMessage("Güncellemek için uygulamayı aç")
        }
    }

    /// With the app's lock on there is no amount in the snapshot, so unlocking the phone wouldn't show it.
    static func whyHidden(byApp: Bool) -> LocalizedStringKey {
        byApp ? "Uygulama kilidi gizliyor" : "Kilidi açınca görünür"
    }

    private func hidden(_ why: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: Space.tight) {
            Text("Net varlık").font(.headline).shrinksInWidget(.headline)
            Text(why).quiet().font(.subheadline).shrinksInWidget(.subheadline)
            Spacer(minLength: 0)
        }
        .dynamicTypeSize(...WidgetText.largestSentence)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func open(_ amount: Decimal, missing: Missing?, isPartial: Bool) -> some View {
        let format = NumberFormat(language: .ofApp)
        func page(debt: Bool) -> some View {
            VStack(alignment: .leading, spacing: Space.tight) {
                Self.named((isPartial ? Text("Net varlık, eksik") : Text("Net varlık")).quiet(), spacing: Space.tight) {
                    Text(verbatim: format.lira(amount))
                        .asWidgetFigure()
                        .accessibilityLabel(Text(verbatim: format.lira(amount).spoken))
                        .isPrivate()
                }
                Spacer(minLength: 0)
                if debt, let missing {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(verbatim: missing.name)
                        Text(verbatim: format.lira(missing.amount)).monospacedDigit()
                            .accessibilityLabel(Text(verbatim: format.lira(missing.amount).spoken))
                    }
                    .font(.footnote)
                    .lineLimit(1)
                    .shrinksInWidget(.footnote)
                    .foregroundStyle(Palette.ikincil)
                    .isPrivate()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        return ViewThatFits(in: .vertical) {
            page(debt: true)
            page(debt: false)
        }
        .accessibilityElement(children: .combine)
    }
}
