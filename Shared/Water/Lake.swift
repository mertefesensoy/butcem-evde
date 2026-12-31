import SwiftUI

/// A lake with something written on it. The water's height is exactly `level`, 0 to 1, of the distance from
/// the bottom edge to the top edge, or to the `LakeLine` if the content has one. There is no smallest height
/// and no rounding; a level outside 0 to 1 stops at the end.
///
///     Lake(level: lake.fraction, minHeight: 220) {
///         VStack(alignment: .leading) {
///             Text("Kalan borç")
///             Spacer()
///             Text("Net varlık")
///         }
///         .frame(maxWidth: .infinity, alignment: .leading)
///         .padding()
///     }
///
/// The lake is as large as its content, at least `minHeight` tall, and as wide as it can be. Everything
/// moves to its new level in 400 ms without a bounce, or at once with Reduce Motion.
///
/// **Give the content no colours.** It is drawn twice in the same place, in `derin` for the sky and over it in
/// white where water covers it, so every part of every letter can be read at every level (ADR-0022). Because
/// of that the content must look the same both times: keep `@State`, tasks and `.ready` outside. A control
/// belongs on the first copy only; `.drawnOnce()` keeps its place free on the second one.
///
/// VoiceOver, taps and tests see one copy. The level itself is only a picture: say its number in the content.
struct Lake<Content: View>: View {
    private let level: Double
    private let minHeight: CGFloat
    private let drop: Moment.Frame?
    private let hasShore: Bool
    private let content: Content

    /// - Parameter hasShore: draws the far bank behind the water and the depth under it. Both are measured from the
    ///   surface, so they never change where it is or what it says.
    init(level: Double, minHeight: CGFloat = 0, hasShore: Bool = false, @ViewBuilder content: () -> Content) {
        self.level = level
        self.minHeight = minHeight
        self.hasShore = hasShore
        drop = nil
        self.content = content()
    }

    /// One picture of the signature moment. A clock draws the next one, so nothing is animated here.
    init(_ frame: Moment.Frame, minHeight: CGFloat = 0, hasShore: Bool = false, @ViewBuilder content: () -> Content) {
        level = frame.level
        self.minHeight = minHeight
        self.hasShore = hasShore
        drop = frame
        self.content = content()
    }

    var body: some View {
        // The smallest height is inside, so that both copies are laid out alike.
        let page = content.frame(maxWidth: .infinity, minHeight: minHeight, alignment: .topLeading)
        page
            .environment(\.lakeInk, .sky)
            .foregroundStyle(Palette.derin)
            .overlayPreferenceValue(LakeLineKey.self) { line in
                GeometryReader { space in
                    page
                        .frame(width: space.size.width, height: space.size.height)
                        .environment(\.lakeInk, .water)
                        .foregroundStyle(Color.white)
                        .mask { water(upTo: line, in: space) }
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            .backgroundPreferenceValue(LakeLineKey.self) { line in
                GeometryReader { space in
                    ZStack {
                        Palette.sig
                        let top = line.map { space[$0].y } ?? 0
                        if hasShore { Shore(part: .bank, level: level, line: top).drawn(Palette.uzak, isMoving: drop == nil) }
                        water(upTo: line, in: space).foregroundStyle(Palette.derin)
                        if hasShore {
                            Shore(part: .depth, level: level, line: top).drawn(Palette.dip, isMoving: drop == nil)
                            Shore(part: .bottom, level: level, line: top).drawn(Palette.enDip, isMoving: drop == nil)
                        }
                    }
                }
                .accessibilityHidden(true)
            }
    }

    private func water(upTo line: Anchor<CGPoint>?, in space: GeometryProxy) -> some View {
        LakeWater(level: level, line: line.map { space[$0].y } ?? 0, drop: drop)
    }
}

/// The dotted line that means 100%. Put it into a `Lake`'s content, across its whole width.
struct LakeLine: View {
    var body: some View {
        Dots()
            .stroke(style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [2, 6]))
            .frame(height: 2)
            .frame(maxWidth: .infinity)
            .anchorPreference(key: LakeLineKey.self, value: .center) { $0 }
            .accessibilityHidden(true)
    }

    private struct Dots: Shape {
        func path(in rect: CGRect) -> Path {
            Path { p in
                p.move(to: CGPoint(x: rect.minX, y: rect.midY))
                p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            }
        }
    }
}

/// Which of the two copies of a lake's content this is.
enum LakeInk: Sendable {
    /// Dark on the sky. The copy that takes taps and that VoiceOver reads.
    case sky
    /// White, and seen only where water covers it.
    case water
}

extension EnvironmentValues {
    @Entry var lakeInk = LakeInk.sky
}

extension View {
    /// For a control on a lake that brings its own colours and reads on both sky and water: the white copy
    /// only keeps its place free.
    func drawnOnce() -> some View { modifier(DrawnOnce()) }
}

private struct DrawnOnce: ViewModifier {
    @Environment(\.lakeInk) private var ink

    func body(content: Content) -> some View { content.opacity(ink == .sky ? 1 : 0) }
}

private struct LakeLineKey: PreferenceKey {
    static var defaultValue: Anchor<CGPoint>? { nil }
    static func reduce(value: inout Anchor<CGPoint>?, nextValue: () -> Anchor<CGPoint>?) { value = value ?? nextValue() }
}

// MARK: The water

/// Everything that is lake: the water, and during the moment the column and the bead. The same view colours
/// the scene and cuts out the white text, so the two can't disagree.
private struct LakeWater: View {
    let level: Double
    let line: CGFloat
    let drop: Moment.Frame?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            WaterSurface(level: level, line: line, column: drop?.column ?? 0, rest: drop?.rest ?? level)
            // A shape of its own: where two parts of one path run opposite ways, there would be a hole.
            if let bead = drop?.bead {
                LakeBead(bead: bead, level: level, line: line, rest: drop?.rest ?? level)
            }
        }
        .animation(drop == nil && !reduceMotion ? .easeInOut(duration: 0.4) : nil, value: level)
    }
}

/// The water of a lake with a flat surface, and the column that stands on it.
struct WaterSurface: Shape {
    var level: Double
    /// Where 1 is, from the top.
    let line: CGFloat
    /// The column's height, where 1 is the mark's own.
    var column = 0.0
    /// The level after the moment.
    var rest = 0.0

    /// The drop falls at 72% of the width, beside the percentage. A grid step of the mark is 2.4 points here.
    static let dropPlace: CGFloat = 0.72
    static let dropUnit: CGFloat = 2.4

    var animatableData: Double {
        get { level }
        set { level = newValue }
    }

    /// Where the surface is, from the top, in a lake of this height.
    static func surface(at level: Double, line: CGFloat, height: CGFloat) -> CGFloat {
        let level = level.isNaN ? 0 : min(max(level, 0), 1)
        return height - CGFloat(level) * (height - line)
    }

    /// The length of a grid step in this lake.
    static func unit(rest: Double, line: CGFloat, height: CGFloat) -> CGFloat {
        Brand.unit(dropUnit, air: surface(at: rest, line: line, height: height))
    }

    func path(in rect: CGRect) -> Path {
        let y = rect.minY + Self.surface(at: level, line: line, height: rect.height)
        var water = Path(CGRect(x: rect.minX, y: y, width: rect.width, height: rect.maxY - y))
        if column > 0 {
            let foot = CGPoint(x: rect.minX + rect.width * Self.dropPlace, y: y)
            water.addPath(Brand.column(height: CGFloat(column), at: foot, unit: Self.unit(rest: rest, line: line, height: rect.height)))
        }
        return water
    }
}

/// What lies around the water: the far bank, and two steps of depth. Their edges are curves, so that none of them can
/// be taken for a second surface, which is always a straight line.
struct Shore: Shape {
    enum Part { case bank, depth, bottom }

    let part: Part
    var level: Double
    let line: CGFloat

    var animatableData: Double {
        get { level }
        set { level = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let y = WaterSurface.surface(at: level, line: line, height: rect.height), deep = rect.height - y
        func at(_ x: CGFloat, _ down: CGFloat) -> CGPoint { CGPoint(x: rect.minX + rect.width * x, y: rect.minY + down) }
        return Path { p in
            switch part {
            case .bank:
                // In the lowest third of the sky, so that it stays under a line of text there, and gone when there is
                // none. A lake as high as the screen has a higher one.
                let tall = min(y / 3, max(32, min(64, y / 5)))
                guard tall > 0 else { return }
                p.move(to: at(0, y))
                p.addLine(to: at(0, y - tall * 0.45))
                p.addCurve(to: at(0.36, y - tall * 0.3), control1: at(0.12, y - tall * 0.85), control2: at(0.24, y - tall * 0.75))
                p.addCurve(to: at(0.8, y - tall * 0.35), control1: at(0.5, y - tall), control2: at(0.68, y - tall * 0.92))
                p.addCurve(to: at(1, y - tall * 0.48), control1: at(0.88, y - tall * 0.6), control2: at(0.95, y - tall * 0.6))
                p.addLine(to: at(1, y))
            case .depth: slope(&p, from: 0.42, by: 0.16, y, deep, at)
            case .bottom: slope(&p, from: 0.78, by: 0.18, y, deep, at)
            }
            p.closeSubpath()
        }
    }

    /// Starts `share` of the way down and swings by `swing` of the depth.
    private func slope(_ p: inout Path, from share: CGFloat, by swing: CGFloat, _ y: CGFloat, _ deep: CGFloat, _ at: (CGFloat, CGFloat) -> CGPoint) {
        guard deep > 0 else { return }
        p.move(to: at(0, y + deep * share))
        p.addCurve(to: at(1, y + deep * (share - swing / 2)),
                   control1: at(0.32, y + deep * (share - swing)), control2: at(0.6, y + deep * (share + swing)))
        p.addLine(to: at(1, y + deep))
        p.addLine(to: at(0, y + deep))
    }
}

extension Shore {
    /// It moves with the water, in the same time; during the moment a clock draws every picture instead.
    @MainActor fileprivate func drawn(_ color: Color, isMoving: Bool) -> some View { DrawnShore(shore: self, color: color, isMoving: isMoving) }
}

private struct DrawnShore: View {
    let shore: Shore
    let color: Color
    let isMoving: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        shore.fill(color).animation(isMoving && !reduceMotion ? .easeInOut(duration: 0.4) : nil, value: shore.level)
    }
}

private struct LakeBead: Shape {
    let bead: Moment.Bead
    let level: Double
    let line: CGFloat
    let rest: Double

    func path(in rect: CGRect) -> Path {
        let depth = WaterSurface.surface(at: level, line: line, height: rect.height)
        let unit = WaterSurface.unit(rest: rest, line: line, height: rect.height)
        guard unit > 0 else { return Path() }
        let water = CGPoint(x: rect.minX + rect.width * WaterSurface.dropPlace, y: rect.minY + depth)
        switch bead {
        case .falling(let left):
            // It starts just out of sight, over the lake's top edge.
            return Brand.bead(rise: (depth / unit + Brand.beadRadius) * CGFloat(left), at: water, unit: unit)
        case .thrown(let rise):
            return Brand.bead(rise: CGFloat(rise), at: water, unit: unit)
        }
    }
}
