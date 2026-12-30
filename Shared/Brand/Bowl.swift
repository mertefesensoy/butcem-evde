import MoneyCore
import SwiftUI
import WidgetKit

/// A small round gauge, taken from the p of the wordmark: a ring holding water with a flat surface.
///
/// `level` is the share of the **inside** height that is under water, 0 to 1; anything outside that range is
/// clamped, and a value that isn't a number is empty. Full always means done, so never use it for spending
/// against a limit or for something bad that grows.
///
/// Give it a frame from 20 to 160 points; it keeps itself square. A change of level animates when the caller
/// animates it. The number belongs next to it as text, because a picture alone isn't exact.
///
/// With a `label` it is one VoiceOver element that reads the label and the level as a percentage. Without
/// one it is hidden from VoiceOver, for places where the text beside it already says the number.
///
/// Wherever the system draws widgets in one colour (the Lock Screen, tinted Home Screens) the bowl does too:
/// water and ring are solid, and what is empty stays clear. `oneColour` asks for that anywhere else.
struct Bowl: View {
    let level: Double
    private let label: Text?
    private let oneColour: Bool

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.widgetRenderingMode) private var renderingMode

    init(level: Double, label: Text? = nil, oneColour: Bool = false) {
        self.level = level.isNaN ? 0 : min(max(level, 0), 1)
        self.label = label
        self.oneColour = oneColour
    }

    var body: some View {
        ZStack {
            BowlWater(level: level)
                .fill(isOneColour ? Color.primary : water)
                .widgetAccentable()
            BowlRing()
                .fill(isOneColour ? Color.primary : ring)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement()
        .accessibilityLabel(label ?? Text(verbatim: ""))
        .accessibilityValue(Text(verbatim: Self.percentage(level, language: Language(code: Bundle.main.preferredLocalizations.first ?? "tr"))))
        .accessibilityHidden(label == nil)
    }

    private var isOneColour: Bool { oneColour || renderingMode != .fullColor }

    private var ring: Color { colorScheme == .dark ? Brand.halkaDark : Brand.halka }

    /// Light water on white is only 1.7:1. The ring carries it, but Increase Contrast gets darker water, 3.9:1.
    private var water: Color {
        contrast == .increased && colorScheme == .light ? Brand.su : Brand.sig
    }

    /// The percentage as it is written beside a bowl: one place, and never 100 before it is done.
    static func percentage(_ level: Double, language: Language) -> String {
        NumberFormat(language: language).progress(WaterLevel(ratio: Decimal(level)))
    }
}

private struct BowlRing: Shape {
    func path(in rect: CGRect) -> Path {
        let width = rect.width * Brand.bowlRing
        return Path(ellipseIn: rect.insetBy(dx: width / 2, dy: width / 2))
            .strokedPath(StrokeStyle(lineWidth: width))
    }
}

/// The part of the inside that lies under the surface, a circle cut by a level line.
struct BowlWater: Shape {
    var level: Double

    var animatableData: Double {
        get { level }
        set { level = newValue }
    }

    /// The box around the bowl's inside, in a bowl that fills the square `rect`. Its height is what a level is a share of.
    static func inside(of rect: CGRect) -> CGRect {
        rect.insetBy(dx: rect.width * Brand.bowlRing, dy: rect.width * Brand.bowlRing)
    }

    /// The height of the water at `level`, up from the lowest point of the inside.
    static func height(at level: Double, in rect: CGRect) -> CGFloat {
        inside(of: rect).height * CGFloat(level)
    }

    func path(in rect: CGRect) -> Path {
        // A spring can carry the level past either end for a moment.
        guard level > 0 else { return Path() }
        let inside = Self.inside(of: rect)
        let radius = inside.width / 2 + rect.width * Brand.bowlOverlap
        // How far the surface is below the centre, and the angle at which it meets the circle on the right.
        let surface = inside.maxY - Self.height(at: level, in: rect) - rect.midY
        let angle = level < 1 ? asin(surface / radius) : -.pi / 2
        return Path { p in
            p.addRelativeArc(
                center: CGPoint(x: rect.midX, y: rect.midY), radius: radius,
                startAngle: .radians(Double(angle)), delta: .radians(.pi - 2 * Double(angle))
            )
            p.closeSubpath()
        }
    }
}
