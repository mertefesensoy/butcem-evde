import MoneyCore
import SwiftUI

/// The categories a person uses most, one tap away (FR-TRX-005), and the way to all of them.
///
/// Up to six chips on at most three rows; when they don't fit, the least used ones go first. At
/// accessibility text sizes they are full-width rows.
struct CategoryChips: View {
    let categories: [TransactionCategory]
    let chosen: TransactionCategory?
    let choose: @MainActor (TransactionCategory) -> Void
    let showAll: @MainActor () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            ForEach(CategoryChips.rowsInOrder(categories)) { category in
                let isChosen = category == chosen
                Button { choose(category) } label: {
                    HStack(alignment: .firstTextBaseline, spacing: Space.small) {
                        if isChosen { Image(systemName: "checkmark").foregroundStyle(Palette.gol) }
                        Text(verbatim: category.label).foregroundStyle(Color.primary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .accessibilityAddTraits(isChosen ? .isSelected : [])
            }
            Button("Tüm kategoriler", action: showAll).frame(minHeight: 44)
        } else {
            ViewThatFits(in: .horizontal) {
                ForEach(CategoryChips.choices(categories), id: \.count) { flow($0) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // Beside the chips: the number pad has no key that closes it, and a bar over it would cover them.
            .contentShape(Rectangle())
            .onTapGesture { Keyboard.close() }
        }
    }

    private func flow(_ categories: [TransactionCategory]) -> some View {
        ChipFlow(rows: 3) {
            ForEach(categories) { category in
                Chip(title: Text(verbatim: category.label), drawing: category.drawing, isChosen: category == chosen) { choose(category) }
            }
            Chip(title: Text("Tüm kategoriler"), isChosen: false, action: showAll)
        }
    }

    /// All of them, then fewer and fewer, down to three. "Diğer" never goes.
    nonisolated static func choices(_ categories: [TransactionCategory]) -> [[TransactionCategory]] {
        guard categories.count > 3 else { return [categories] }
        return (3...categories.count).reversed().map { count in
            let first = Array(categories.prefix(count))
            guard categories.contains(.other), !first.contains(.other) else { return first }
            return first.dropLast() + [.other]
        }
    }

    /// For full-width rows: "Diğer" goes up to the second place, so it is above the keypad too.
    nonisolated static func rowsInOrder(_ categories: [TransactionCategory]) -> [TransactionCategory] {
        guard let place = categories.firstIndex(of: .other), place > 1 else { return categories }
        var list = categories
        list.insert(list.remove(at: place), at: 1)
        return list
    }
}

/// A capsule to tap. The checkmark takes the symbol's place, so choosing one moves nothing.
///
/// The symbol lies over the button, in the room its name leaves. Inside the button, iOS 27 made a second element of the
/// label, and the audit couldn't tell whether that one grows (runs 52926076486 and 52946926683).
private struct Chip: View {
    let title: Text
    var drawing: Drawing?
    let isChosen: Bool
    let action: @MainActor () -> Void
    @ScaledMetric(relativeTo: .body) private var mark: CGFloat = 14
    @ScaledMetric(relativeTo: .body) private var symbol: CGFloat = 20

    var body: some View {
        Button(action: action) {
            title
                .padding(.leading, isChosen || drawing != nil ? symbol + Space.tight : 0)
                .padding(.horizontal, Space.medium)
                .padding(.vertical, Space.small)
                .frame(minHeight: 44)
                .foregroundStyle(isChosen ? Palette.golUstu : Color.primary)
                .background(isChosen ? Palette.gol : Color(.tertiarySystemFill), in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
        .overlay(alignment: .leading) {
            Group {
                if isChosen {
                    Image(systemName: "checkmark").resizable().scaledToFit().fontWeight(.bold).frame(width: mark)
                        .frame(width: symbol, height: symbol)
                        .foregroundStyle(Palette.golUstu)
                } else if let drawing {
                    OwnSymbol(drawing, ink: .primary, size: 20)
                }
            }
            .padding(.leading, Space.medium)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

/// Puts chips one after another and starts a new row when the next one doesn't fit.
///
/// Its ideal width is the narrowest one that needs no more than `rows` rows. That is how `ViewThatFits`
/// can tell whether a set of chips is too much for the screen.
struct ChipFlow: Layout {
    var rows: Int
    var gap: CGFloat = Space.small

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let ideal = subviews.map { $0.sizeThatFits(.unspecified).width }
        let width = proposal.width ?? ChipFlow.narrowestWidth(ideal, rows: rows, gap: gap)
        let placed = lines(of: subviews, in: width)
        let height = placed.reduce(0) { $0 + $1.height } + gap * CGFloat(max(0, placed.count - 1))
        return CGSize(width: placed.map(\.width).max() ?? 0, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var top = bounds.minY
        for line in lines(of: subviews, in: bounds.width) {
            var left = bounds.minX
            for item in line.items {
                subviews[item.index].place(at: CGPoint(x: left, y: top), proposal: ProposedViewSize(item.size))
                left += item.size.width + gap
            }
            top += line.height + gap
        }
    }

    private struct Line {
        var items: [(index: Int, size: CGSize)] = []
        var width: CGFloat = 0, height: CGFloat = 0
    }

    private func lines(of subviews: Subviews, in width: CGFloat) -> [Line] {
        // A name wider than the screen wraps inside its chip.
        let sizes = subviews.map { view in
            let ideal = view.sizeThatFits(.unspecified)
            return ideal.width <= width ? ideal : view.sizeThatFits(ProposedViewSize(width: width, height: nil))
        }
        return ChipFlow.rows(sizes.map(\.width), in: width, gap: gap).map { row in
            Line(items: row.map { ($0, sizes[$0]) },
                 width: row.reduce(0) { $0 + sizes[$1].width } + gap * CGFloat(row.count - 1),
                 height: row.map { sizes[$0].height }.max() ?? 0)
        }
    }

    /// Which chips stand on which row.
    static func rows(_ widths: [CGFloat], in width: CGFloat, gap: CGFloat) -> [Range<Int>] {
        var rows: [Range<Int>] = [], start = 0, used: CGFloat = 0
        for (i, chip) in widths.enumerated() {
            // Half a point of tolerance: widths are sums of rounded numbers.
            if i > start, used + gap + chip > width + 0.5 {
                rows.append(start..<i)
                start = i
                used = chip
            } else {
                used += i > start ? gap + chip : chip
            }
        }
        if start < widths.count { rows.append(start..<widths.count) }
        return rows
    }

    /// The narrowest width at which the chips stand on no more than so many rows.
    static func narrowestWidth(_ widths: [CGFloat], rows wanted: Int, gap: CGFloat) -> CGFloat {
        // It is always the width of some chips next to each other.
        var candidates: [CGFloat] = []
        for first in widths.indices {
            var width = -gap
            for chip in widths[first...] {
                width += gap + chip
                candidates.append(width)
            }
        }
        return candidates.sorted().first { candidate in
            widths.allSatisfy { $0 <= candidate } && rows(widths, in: candidate, gap: gap).count <= wanted
        } ?? 0
    }
}
