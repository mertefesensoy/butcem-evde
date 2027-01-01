import MoneyCore
import SwiftUI

/// The lake card (FR-LAK-002). Its full height is everything owned: water is net worth, sky is what is missing, which is
/// debt and, when it is below zero, money in hand.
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
                    sky(format).accessibilityHidden(true)
                    figure(format)
                }
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    // `fixedSize`: an amount may shrink to fit the width, never to save height.
                    sky(format).fixedSize(horizontal: false, vertical: true).accessibilityHidden(true)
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

    /// What "Kopyala" puts on the clipboard: the figure as the card shows it.
    static func copied(_ net: NetWorth, language: Language) -> String { NumberFormat(language: language).lira(net.amount) }

    private func copy() {
        Clipboard.copy(Self.copied(net, language: language))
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
            Button { copy() } label: { CopySymbol(isDone: isCopied) }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Kopyala, \(Text(name))"))
                .offset(x: CopySymbol.reach, y: -Space.medium)
        }
    }

    /// What is missing, line by line.
    private func sky(_ format: NumberFormat) -> some View {
        VStack(alignment: .leading, spacing: Space.tight) {
            if net.shortfall > 0 { line(Text("Eldeki para"), format.lira(-net.shortfall)) }
            if net.debt > 0 {
                line(Text("Kalan borç"), format.lira(net.debt))
            } else if net.shortfall == 0 {
                Text("Borç yok").font(.subheadline)
            }
        }
    }

    private func line(_ name: Text, _ amount: String) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.tight))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Space.medium))
        return layout {
            name.frame(maxWidth: .infinity, alignment: .leading)
            Text(verbatim: amount)
                .fontWeight(.semibold)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
        .font(.subheadline)
    }

    private var level: WaterLevel {
        if case .water(let level) = net.lake { return level }
        return WaterLevel(ratio: 0)
    }

    private var name: String {
        isPartial ? String(localized: "Net varlık, eksik") : String(localized: "Net varlık")
    }

    /// Debt alone is more than everything owned. With money in hand below zero the sky says what is missing, and "your
    /// debt" would be the wrong reason.
    private var isDebtLarger: Bool { net.lake == .debtIsLarger && net.shortfall == 0 }

    private func lastLine(_ format: NumberFormat, spoken: Bool) -> String {
        let amount = format.lira(isDebtLarger ? -net.amount : net.owned)
        let text = spoken ? amount.spoken : amount.unbroken
        return isDebtLarger
            ? String(localized: "Borcun, sahip olduklarından \(text) fazla.")
            : String(localized: "Sahip olduklarının toplamı \(text)")
    }

    /// "Net varlık, 214.400 lira. Kalan borç, 70.100 lira. Sahip olduklarının toplamı 284.500 lira. Su %75,4."
    private func spoken(_ format: NumberFormat) -> Text {
        var parts = ["\(name), \(format.lira(net.amount).spoken)"]
        if net.shortfall > 0 { parts.append("\(String(localized: "Eldeki para")), \(format.lira(-net.shortfall).spoken)") }
        if net.debt > 0, !isDebtLarger {
            parts.append("\(String(localized: "Kalan borç")), \(format.lira(net.debt).spoken)")
        } else if net.owed == 0 {
            parts.append(String(localized: "Borç yok"))
        }
        parts.append(lastLine(format, spoken: true))
        if case .water(let level) = net.lake { parts.append(String(localized: "Su seviyesi \(format.progress(level))")) }
        return Text(verbatim: parts.map { $0.hasSuffix(".") ? $0 : $0 + "." }.joined(separator: " "))
    }
}
