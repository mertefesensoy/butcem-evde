import MoneyCore
import SwiftUI

/// One of the app's own symbols: a line, and one solid bead (docs/design/README.md, "Symbols"). The bead has the
/// colour that the row means already, so it never says anything new. It grows with the text, up to 44 points, and
/// VoiceOver skips it, because the name stands beside it.
struct OwnSymbol: View {
    let drawing: Drawing
    var bead = Palette.halka
    var ink = Palette.halka
    @ScaledMetric(relativeTo: .body) private var size: CGFloat

    init(_ drawing: Drawing, bead: Color = Palette.halka, ink: Color = Palette.halka, size: CGFloat = 26) {
        self.drawing = drawing
        self.bead = bead
        self.ink = ink
        _size = ScaledMetric(wrappedValue: size, relativeTo: .body)
    }

    var body: some View {
        ZStack {
            Image("simge-\(drawing.rawValue)").resizable().foregroundStyle(ink)
            Image("simge-\(drawing.rawValue)-boncuk").resizable().foregroundStyle(bead)
        }
        .frame(width: min(size, 44), height: min(size, 44))
        .accessibilityHidden(true)
    }
}

/// A row with its symbol in front. At the accessibility sizes the words need the whole width, and the symbol, which
/// only repeats them, goes.
struct SymbolRow<Content: View>: View {
    private let symbol: OwnSymbol
    private let content: Content
    @Environment(\.dynamicTypeSize) private var typeSize

    init(_ drawing: Drawing, bead: Color = Palette.halka, @ViewBuilder content: () -> Content) {
        symbol = OwnSymbol(drawing, bead: bead)
        self.content = content()
    }

    var body: some View {
        if typeSize.isAccessibilitySize {
            content
        } else {
            HStack(spacing: Space.medium) {
                symbol
                content
            }
        }
    }
}

extension TransactionCategory {
    /// A label for a word of the person's own.
    var drawing: Drawing { builtIn?.drawing ?? .own }
}

extension TransactionKind {
    /// The bead's colour. What no total counts keeps the colour of the line.
    var bead: Color {
        switch self {
        case .spending: Palette.gider
        case .income: Palette.gelir
        case .investment: Palette.yatirim
        case .sale, .transfer, .carryOver: Palette.halka
        }
    }
}

extension AssetKind {
    var drawing: Drawing {
        switch self {
        case .stock: .stockPurchase
        case .gold: .goldPurchase
        case .fund: .fund
        case .currency: .currencyPurchase
        case .crypto: .crypto
        case .cash: .cashSpending
        case .other: .otherInvestment
        }
    }

    /// Cash isn't invested.
    var bead: Color { self == .cash ? Palette.halka : Palette.yatirim }
}
