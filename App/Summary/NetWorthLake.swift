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
                    debt(format)
                    figure(format)
                }
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    // `fixedSize`: an amount may shrink to fit the width, never to save height.
                    debt(format).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: Space.large)
                    figure(format).fixedSize(horizontal: false, vertical: true)
                }
                .padding(Space.standard)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken(format))
        .accessibilityAction(named: Text("Kopyala")) { copy(format) }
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
        // Beside the name, over the figure's empty end. It has no colour of its own, so it reads on sky and in water.
        .overlay(alignment: .topTrailing) {
            Button { copy(format) } label: { CopySymbol(isDone: isCopied).frame(width: 44, height: 44).contentShape(Rectangle()) }
                .buttonStyle(.plain)
                .offset(x: Space.medium, y: -Space.medium)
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

/// Two texts on a lake whose surface doesn't cut through either: at the largest sizes a line through the debt
/// looks as if it were crossed out. The first text stands on top and the second at the bottom, or both on the
/// same side of the surface, whichever needs the lower card. The level itself is never touched.
struct ClearOfTheWaterline: Layout {
    let level: Double

    private static let edge = Space.standard, between = Space.large
    /// The least distance from a text to the surface.
    private static let clearance = Space.small

    struct Places: Equatable {
        var height: CGFloat
        var first: CGFloat
        var second: CGFloat
    }

    /// Where two texts of these heights start, in a card that is at least `least` tall.
    static func places(first: CGFloat, second: CGFloat, level: Double, least: CGFloat) -> Places {
        let water = CGFloat(level), sky = 1 - water, stacked = first + between + second
        // How tall the card has to be for each of the three ways. A part that doesn't exist needs infinity.
        func height(_ part: CGFloat, _ text: CGFloat) -> CGFloat { part > 0 ? (text + clearance + edge) / part : .infinity }
        let apart = max(height(sky, first), height(water, second))
        let under = height(water, stacked), over = height(sky, stacked)
        let card = max(min(apart, under, over), stacked + 2 * edge, least)
        let surface = card * sky
        if apart <= card { return Places(height: card, first: edge, second: card - edge - second) }
        if under <= card { return Places(height: card, first: max(edge, surface + clearance), second: card - edge - second) }
        let end = min(card - edge, surface - clearance)
        return Places(height: card, first: edge, second: end - second)
    }

    private func places(width: CGFloat, least: CGFloat, _ subviews: Subviews) -> Places {
        let heights = subviews.map { $0.sizeThatFits(ProposedViewSize(width: width - 2 * Self.edge, height: nil)).height }
        return Self.places(first: heights[0], second: heights[1], level: level, least: least)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions().width
        return CGSize(width: width, height: places(width: width, least: 220, subviews).height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let spots = places(width: bounds.width, least: bounds.height, subviews)
        let inner = ProposedViewSize(width: bounds.width - 2 * Self.edge, height: nil)
        for (subview, y) in zip(subviews, [spots.first, spots.second]) {
            subview.place(at: CGPoint(x: bounds.minX + Self.edge, y: bounds.minY + y), proposal: inner)
        }
    }
}
