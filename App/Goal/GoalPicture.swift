import Foundation
import MoneyCore

/// What to draw for a goal at one point in time: at rest, held behind a closing sheet, or during the moment.
/// The lake and the bowls of further goals share it, so their numbers and their water can't disagree.
struct GoalPicture: Equatable {
    /// The figures to write.
    let shown: GoalProgress
    /// The drop, while it moves. Nil at rest and with Reduce Motion.
    let drop: Moment.Frame?
    /// With Reduce Motion the old picture lies over this one and fades out.
    let fading: Fading?

    struct Fading: Equatable {
        let old: GoalProgress
        let opacity: Double
    }

    /// - Parameters:
    ///   - now: the goal's present figures.
    ///   - old: the figures before the money went in; nil at rest.
    ///   - time: seconds since the drop began to fall; nil while the sheet is still closing.
    ///   - fades: Reduce Motion is on.
    init(now: GoalProgress, old: GoalProgress?, time: TimeInterval?, fades: Bool) {
        guard let old else {
            self.init(shown: now)
            return
        }
        guard let time else {
            self.init(shown: old)
            return
        }
        if fades {
            self.init(shown: now, fading: Fading(old: old, opacity: 1 - Moment.fadeIn(at: time)))
        } else {
            let drop = Moment(from: old.level.fraction, to: now.level.fraction).frame(at: time)
            self.init(shown: drop.hasLanded ? now : old, drop: drop)
        }
    }

    private init(shown: GoalProgress, drop: Moment.Frame? = nil, fading: Fading? = nil) {
        self.shown = shown
        self.drop = drop
        self.fading = fading
    }
}
