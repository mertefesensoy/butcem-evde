import SwiftUI

/// Two texts on a lake whose surface doesn't cut through either: a small or a very large text with a line through it
/// looks as if it were crossed out. The first text stands on top and the second at the bottom, or both on the
/// same side of the surface, whichever needs the lower card. The level itself is never touched.
///
/// It is as high as that needs, and at least `least`. In a place whose height is given (a widget), pass `fills`: it
/// then takes all of it, and `ViewThatFits` can ask first whether it is enough.
struct ClearOfTheWaterline: Layout {
    let level: Double
    var least: CGFloat = 220
    var fills = false
    var room = Room()

    /// Distances in points: to the card's edge, between the two texts, and from a text to the surface.
    struct Room {
        var edge = Space.standard, between = Space.large, clearance = Space.small
    }

    struct Places: Equatable {
        var height: CGFloat
        var first: CGFloat
        var second: CGFloat
    }

    /// Where two texts of these heights start, in a card that is at least `least` tall.
    static func places(first: CGFloat, second: CGFloat, level: Double, least: CGFloat, room: Room = Room()) -> Places {
        let edge = room.edge, clearance = room.clearance
        let water = CGFloat(level), sky = 1 - water, stacked = first + room.between + second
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
        let heights = subviews.map { $0.sizeThatFits(ProposedViewSize(width: width - 2 * room.edge, height: nil)).height }
        return Self.places(first: heights[0], second: heights[1], level: level, least: least, room: room)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions().width
        let needed = places(width: width, least: least, subviews).height
        guard fills, let given = proposal.height, given.isFinite else { return CGSize(width: width, height: needed) }
        return CGSize(width: width, height: max(needed, given))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let spots = places(width: bounds.width, least: bounds.height, subviews)
        let inner = ProposedViewSize(width: bounds.width - 2 * room.edge, height: nil)
        for (subview, y) in zip(subviews, [spots.first, spots.second]) {
            subview.place(at: CGPoint(x: bounds.minX + room.edge, y: bounds.minY + y), proposal: inner)
        }
    }
}
