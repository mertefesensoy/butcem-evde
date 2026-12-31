import MoneyCore
import SwiftUI

/// The lake card (FR-LAK-002). Its full height is everything owned: water is net worth, sky is debt.
/// The level moves when a figure changes, never with a drop: only the goal plays that (ADR-0021).
struct NetWorthLake: View {
    let net: NetWorth
    /// An asset in dollars isn't counted, because there is no rate for today.
    let isPartial: Bool
    let language: Language
    @Environment(\.dynamicTypeSize) private var typeSize
    // Outside the lake: its content is drawn twice.
    @State private var copies = 0
    @State private var isCopied = false

    var body: some View {
        let format = NumberFormat(language: language)
        Lake(level: level.fraction, minHeight: 220, hasShore: true) {
            if typeSize.isAccessibilitySize {
                ClearOfTheWaterline(level: level.fraction) {
                    debt(format).accessibilityHidden(true)
                    figure(format)
                }
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    // `fixedSize`: an amount may shrink to fit the width, never to save height.
                    debt(format).fixedSize(horizontal: false, vertical: true).accessibilityHidden(true)
                    Spacer(minLength: Space.large)
                    figure(format).fixedSize(horizontal: false, vertical: true)
                }
                .padding(Space.standard)
            }
        }
        // One sentence for all the texts. Not around the card: the button has to stay an element of its own, or Voice
        // Control has nothing to tap.
        .background {
            Color.clear.accessibilityElement().accessibilityLabel(spoken(format)).accessibilitySortPriority(1)
        }
        .accessibilityElement(children: .contain)
        .confirmsCopy(copies, isDone: $isCopied)
    }

    private func copy(_ format: NumberFormat) {
        Clipboard.copy(format.lira(net.amount))
        copies += 1
    }

    private func figure(_ format: NumberFormat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(name).font(.subheadline)
            Text(verbatim: format.lira(net.amount))
                .font(.figure)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text(lastLine(format, spoken: false)).font(.footnote).padding(.top, Space.tight)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityHidden(true)
        // Beside the name, over the figure's empty end. It has no colour of its own, so it reads on sky and in water.
        .overlay(alignment: .topTrailing) {
            Button { copy(format) } label: { CopySymbol(isDone: isCopied) }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Kopyala, \(Text(name))"))
                .offset(x: CopySymbol.reach, y: -Space.medium)
        }
    }

    @ViewBuilder private func debt(_ format: NumberFormat) -> some View {
        if net.owed > 0 {
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.tight))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Space.medium))
            layout {
                Text("Kalan borç").frame(maxWidth: .infinity, alignment: .leading)
                Text(verbatim: format.lira(net.owed))
                    .fontWeight(.semibold)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
            .font(.subheadline)
        } else {
            Text("Borç yok").font(.subheadline)
        }
    }

    private var level: WaterLevel {
        if case .water(let level) = net.lake { return level }
        return WaterLevel(ratio: 0)
    }

    private var name: String {
        isPartial ? String(localized: "Net varlık, eksik") : String(localized: "Net varlık")
    }

    private func lastLine(_ format: NumberFormat, spoken: Bool) -> String {
        let amount = format.lira(net.lake == .debtIsLarger ? -net.amount : net.owned)
        let text = spoken ? amount.spoken : amount.unbroken
        return net.lake == .debtIsLarger
            ? String(localized: "Borcun, varlıklarından \(text) fazla.")
            : String(localized: "Varlıklarının toplamı \(text)")
    }

    /// "Net varlık, 214.400 lira. Kalan borç, 70.100 lira. Varlıklarının toplamı 284.500 lira. Su %75,4."
    private func spoken(_ format: NumberFormat) -> Text {
        var parts = ["\(name), \(format.lira(net.amount).spoken)"]
        if net.lake != .debtIsLarger {
            parts.append(net.owed > 0 ? "\(String(localized: "Kalan borç")), \(format.lira(net.owed).spoken)" : String(localized: "Borç yok"))
        }
        parts.append(lastLine(format, spoken: true))
        if case .water(let level) = net.lake { parts.append(String(localized: "Su seviyesi \(format.progress(level))")) }
        return Text(verbatim: parts.map { $0.hasSuffix(".") ? $0 : $0 + "." }.joined(separator: " "))
    }
}
