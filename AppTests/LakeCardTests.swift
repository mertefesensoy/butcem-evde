import SwiftUI
import Testing
@testable import Sip

/// Özet's lake card at the largest text sizes.
@MainActor
struct LakeCardTests {
    /// The surface never cuts through a text, at any level, and the texts neither meet nor leave the card.
    // covers: FR-LAK-002, NFR-A11Y-003
    @Test(arguments: [0, 0.01, 0.2, 0.35, 0.5, 0.754, 0.9, 0.99, 1], [(60.0, 180.0), (110, 260), (40, 40)])
    func noTextIsCrossedOut(level: Double, heights: (Double, Double)) {
        let first = CGFloat(heights.0), second = CGFloat(heights.1)
        let places = ClearOfTheWaterline.places(first: first, second: second, level: level, least: 220)
        let surface = places.height * CGFloat(1 - level)
        for (top, height) in [(places.first, first), (places.second, second)] {
            #expect(top + height <= surface || top >= surface)
        }
        #expect(places.first >= 16 && places.first + first < places.second)
        #expect(places.second + second <= places.height - 15.99 && places.height >= 220)
        // Never more than twice what the texts need by themselves.
        #expect(places.height <= max(220, 2 * (first + second + 48)))
    }

    /// The small widget of every iPhone has room for the debt of the sample in one line, clear of the surface. In
    /// two lines the surface ran through the amount (run 52926076486).
    // covers: FR-LAK-002, NFR-A11Y-003
    @Test(arguments: [141.0, 158, 170])
    func theWidgetsDebtIsNotCrossedOut(height: Double) {
        let room = ClearOfTheWaterline.Room(edge: 16, between: 8, clearance: 4)
        let places = ClearOfTheWaterline.places(first: 16, second: 54, level: 0.754, least: CGFloat(height), room: room)
        let surface = places.height * CGFloat(1 - 0.754)
        #expect(places.height == CGFloat(height))
        #expect(places.first + 16 <= surface || places.first >= surface)
        #expect(places.first + 16 < places.second)
    }

    /// In the card's own height the places are the same: both copies of the text are laid out alike.
    // covers: FR-LAK-002
    @Test func theSecondCopyStandsWhereTheFirstDoes() {
        let once = ClearOfTheWaterline.places(first: 110, second: 260, level: 0.754, least: 220)
        #expect(ClearOfTheWaterline.places(first: 110, second: 260, level: 0.754, least: once.height) == once)
    }
}
