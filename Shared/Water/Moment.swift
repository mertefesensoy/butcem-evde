import Foundation

/// The signature moment as a function of time (DESIGN.md, FR-LAK-004): a bead falls, the water throws up
/// a column with the bead on top, which is the logo, and comes to rest at its new level.
///
/// It only calculates. A clock asks for the frame at the time that has passed since the tap, so tests and
/// pictures can ask for any time.
struct Moment: Equatable, Sendable {
    /// Levels as the water draws them, 0 to 1.
    let from: Double
    let to: Double

    /// Seconds after the start.
    static let landing: TimeInterval = 0.38
    /// The column is highest, and with the bead over it the picture is the mark itself.
    static let peak: TimeInterval = 0.56
    static let columnGone: TimeInterval = 0.90
    static let end: TimeInterval = 0.98
    /// With Reduce Motion the new scene fades in over the old one instead.
    static let fade: TimeInterval = 0.25

    enum Bead: Equatable, Sendable {
        /// The share of the fall that is left: 1 where it starts, 0 with its centre on the water.
        case falling(Double)
        /// How far its centre stands above the water, in steps of the mark's grid.
        case thrown(Double)
    }

    struct Frame: Equatable, Sendable {
        /// The level at which the water will rest. It says how much air the mark has, so that the mark
        /// doesn't change its size while the water rises.
        let rest: Double
        let level: Double
        /// Nil when it is under water.
        let bead: Bead?
        /// The column's height, where 1 is the mark's own.
        let column: Double
        /// The numbers change with the landing.
        let hasLanded: Bool
    }

    func frame(at time: TimeInterval) -> Frame {
        guard time < Self.end else { return Frame(rest: to, level: to, bead: nil, column: 0, hasLanded: true) }
        guard time >= Self.landing else {
            // Gravity: from rest, faster and faster.
            let passed = max(time, 0) / Self.landing
            return Frame(rest: to, level: from, bead: .falling(1 - passed * passed), column: 0, hasLanded: false)
        }
        // The level never goes past the new one, because it is a true number.
        let left = 1 - (time - Self.landing) / (Self.end - Self.landing)
        let level = from + (to - from) * (1 - left * left * left)
        guard time < Self.columnGone else { return Frame(rest: to, level: level, bead: nil, column: 0, hasLanded: true) }

        let top = Double(Brand.beadRise)
        if time < Self.peak {
            let toPeak = 1 - (time - Self.landing) / (Self.peak - Self.landing)
            let height = 1 - toPeak * toPeak
            return Frame(rest: to, level: level, bead: .thrown(top * height), column: height, hasLanded: true)
        }
        // The bead falls a little further than the column, so that it is just under water when the column is gone.
        let passed = (time - Self.peak) / (Self.columnGone - Self.peak)
        let fallen = passed * passed
        return Frame(rest: to, level: level, bead: .thrown(top - (top + Double(Brand.beadRadius)) * fallen), column: 1 - fallen, hasLanded: true)
    }

    /// How much of the new scene covers the old one, 0 to 1, with Reduce Motion. The numbers belong to
    /// their scene, so they change with it.
    static func fadeIn(at time: TimeInterval) -> Double { min(max(time / fade, 0), 1) }
}

extension Brand {
    /// The length of a grid step for a column and a bead that stand on water with this much air above it: the
    /// usual one, or less, so that the bead at its highest isn't cut off.
    static func unit(_ usual: CGFloat, air: CGFloat) -> CGFloat { min(usual, max(0, air) / (beadRise + beadRadius)) }
}
