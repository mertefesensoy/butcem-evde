import SwiftUI
import Testing
@testable import Sip

/// The timeline of the signature moment and the scale of the lake, without a clock or a screen.
struct MomentTests {
    private let moment = Moment(from: 0.4, to: 0.5)
    private func near(_ a: Double, _ b: Double) -> Bool { abs(a - b) < 0.000_001 }

    // covers: FR-LAK-004
    @Test func itStartsWithTheBeadAtTheTopAndTheOldLevel() {
        #expect(moment.frame(at: 0) == .init(rest: 0.5, level: 0.4, bead: .falling(1), column: 0, hasLanded: false))
        // A clock can ask a little too early.
        #expect(moment.frame(at: -0.01) == moment.frame(at: 0))
    }

    // covers: FR-LAK-004
    @Test func nothingChangesUntilTheDropLands() {
        let last = moment.frame(at: 0.379)
        #expect(last.level == 0.4 && last.column == 0 && !last.hasLanded)
        guard case .falling(let left) = last.bead else { Issue.record("the bead isn't falling"); return }
        #expect(left > 0 && left < 0.01)
    }

    // covers: FR-LAK-004
    @Test func itLandsAt380Milliseconds() {
        #expect(moment.frame(at: 0.38) == .init(rest: 0.5, level: 0.4, bead: .thrown(0), column: 0, hasLanded: true))
    }

    // covers: FR-LAK-004
    @Test func atItsHighestItIsTheMark() {
        let frame = moment.frame(at: 0.56)
        #expect(frame.column == 1)
        #expect(frame.bead == .thrown(Double(Brand.beadRise)))
    }

    // covers: FR-LAK-004
    @Test func theColumnIsGoneAt900Milliseconds() {
        let before = moment.frame(at: 0.899), after = moment.frame(at: 0.9)
        #expect(before.column > 0 && before.column < 0.01)
        #expect(after.column == 0 && after.bead == nil)
        #expect(after.level > 0.49 && after.level < 0.5)
    }

    // covers: FR-LAK-004
    @Test func theWaterRestsAt980Milliseconds() {
        let rest = Moment.Frame(rest: 0.5, level: 0.5, bead: nil, column: 0, hasLanded: true)
        #expect(moment.frame(at: 0.98) == rest)
        #expect(moment.frame(at: 60) == rest)
    }

    // covers: FR-LAK-004
    @Test func theLevelOnlyRisesAndNeverPassesTheNewOne() {
        let levels = (0...1000).map { moment.frame(at: Double($0) / 1000).level }
        #expect(zip(levels, levels.dropFirst()).allSatisfy { $0 <= $1 })
        #expect(levels.allSatisfy { $0 >= 0.4 && $0 <= 0.5 })
    }

    // covers: FR-LAK-004
    @Test func nothingJumps() {
        // One step is a millisecond. The bead's fastest is its landing: 2 ÷ 380 of the fall.
        for step in 0..<1000 {
            let a = moment.frame(at: Double(step) / 1000), b = moment.frame(at: Double(step + 1) / 1000)
            #expect(abs(a.level - b.level) < 0.001, "the level at \(step) ms")
            #expect(abs(a.column - b.column) < 0.02, "the column at \(step) ms")
            switch (a.bead, b.bead) {
            case (.falling(let x), .falling(let y)): #expect(abs(x - y) < 0.006, "the fall at \(step) ms")
            case (.thrown(let x), .thrown(let y)): #expect(abs(x - y) < 0.6, "the bead at \(step) ms")
            case (.falling(let x), .thrown(let y)): #expect(x < 0.006 && y < 0.6, "the landing at \(step) ms")
            // It may only vanish under water.
            case (.thrown(let x), nil): #expect(x < -Double(Brand.beadRadius) + 0.6, "the bead vanishes at \(step) ms")
            default: #expect(a.bead == b.bead)
            }
        }
    }

    // covers: NFR-A11Y-004
    @Test func withReduceMotionTheNewSceneFadesIn() {
        #expect(Moment.fadeIn(at: 0) == 0)
        #expect(near(Moment.fadeIn(at: 0.125), 0.5))
        #expect(Moment.fadeIn(at: 0.25) == 1)
        #expect(Moment.fadeIn(at: 9) == 1)
    }

    // covers: FR-LAK-001
    @Test func theWaterStandsExactlyAtItsShareOfTheWayToTheLine() {
        func surface(_ level: Double) -> CGFloat { WaterSurface.surface(at: level, line: 60, height: 560) }
        #expect(surface(0) == 560)
        #expect(surface(1) == 60)
        #expect(abs(surface(0.439) - 340.5) < 0.001)
        // More than the price stops at the line, and nonsense is an empty lake.
        #expect(surface(1.042) == 60)
        #expect(surface(-0.2) == 560)
        #expect(surface(.nan) == 560)
    }
}

/// How large the mark is when there is little air above the water.
struct MarkSizeTests {
    private let steps = Brand.beadRise + Brand.beadRadius

    // covers: FR-LAK-004
    @Test func withEnoughAirItHasItsUsualSize() {
        #expect(Brand.unit(2.4, air: 2.4 * steps) == 2.4)
        #expect(Brand.unit(2.4, air: 600) == 2.4)
    }

    // covers: FR-LAK-004
    @Test func withLittleAirTheBeadStillFitsUnderTheEdge() {
        for air: CGFloat in [130, 60, 5, 0.5] {
            let highest = Brand.unit(2.4, air: air) * steps
            #expect(abs(highest - air) < 0.001, "\(air)")
        }
        #expect(Brand.unit(2.4, air: 0) == 0)
        #expect(Brand.unit(2.4, air: -3) == 0)
    }

    // covers: FR-LAK-004
    @Test func theSizeStaysWhileTheWaterRises() {
        let moment = Moment(from: 0.8, to: 0.95)
        let sizes = [0, 0.2, 0.38, 0.5, 0.56, 0.7, 0.9, 1].map {
            WaterSurface.unit(rest: moment.frame(at: $0).rest, line: 36, height: 620)
        }
        // 36 points above the line and 5% of the 584 below it.
        #expect(abs(sizes[0] * steps - 65.2) < 0.01)
        #expect(Set(sizes).count == 1)
    }
}

/// The drop in a further goal's bowl, at the size it has in the list.
@MainActor
struct BowlSplashTests {
    private let bowl = CGRect(x: 0, y: 0, width: 44, height: 44)

    /// Looks at every point of the bowl and a little around it: how many the splash covers that aren't water
    /// already, and whether it leaves the ring.
    private func look(at frame: Moment.Frame) -> (seen: Int, isOutside: Bool) {
        let path = BowlSplash(drop: frame).path(in: bowl)
        let radius = bowl.width / 2, inside = radius - bowl.width * Brand.bowlRing
        let surface = radius - inside + 2 * inside * CGFloat(1 - frame.level)
        var seen = 0, isOutside = false
        for x in stride(from: CGFloat(-3.5), to: 48, by: 1) {
            for y in stride(from: CGFloat(-3.5), to: 48, by: 1) where path.contains(CGPoint(x: x, y: y)) {
                let distance = hypot(x - radius, y - radius)
                if distance > radius { isOutside = true }
                if distance > inside || y < surface { seen += 1 }
            }
        }
        return (seen, isOutside)
    }

    /// A bead of 3.8 points covers about 11 of these points. Whoever pays in the last of a goal sees it fall, too.
    // covers: FR-LAK-004, FR-GOL-004
    @Test(arguments: [0, 0.35, 0.6, 0.8, 0.89, 0.95, 1])
    func theDropIsSeenAtEveryLevelAndStaysInTheBowl(level: Double) {
        let moment = Moment(from: level, to: min(level + 0.05, 1))
        var most = 0
        for time in stride(from: 0, through: Moment.end, by: 0.04) {
            let view = look(at: moment.frame(at: time))
            if time < Moment.landing { most = max(most, view.seen) }
            #expect(!view.isOutside, "\(time) s")
        }
        #expect(most >= 7)
    }
}
