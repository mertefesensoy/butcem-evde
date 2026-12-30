import Foundation
import MoneyCore
import Observation

/// Plays the signature moment on water that the person is looking at (FR-LAK-004, ADR-0021).
///
/// Adding money goes in three steps, because the record is saved while a sheet still covers the water:
/// 1. `hold` keeps the old level and numbers on screen while the change is saved behind it.
/// 2. `play` starts the drop when the sheet is gone.
/// 3. The view asks `Moment` for the picture at `time(at:)`.
///
/// The drop lands exactly once, whether the clock gets there or the person's second tap does. It doesn't land
/// at all when the person has stopped looking at the water: `settle`.
@MainActor @Observable
final class DropPlayer {
    /// The goal as it was before the money went in. Nil when nothing is held or playing.
    private(set) var old: GoalProgress?
    /// When the drop began to fall. Nil while the sheet is closing, and at rest.
    private var start: Date?
    /// Where a stopped moment stands, for pictures and tests.
    private var stop: TimeInterval?
    /// The numbers and the water are the new ones from here on.
    private(set) var hasLanded = false
    /// Goes up with every landing, for the haptic.
    private(set) var landings = 0

    var isPlaying: Bool { start != nil || stop != nil }

    @ObservationIgnored private let sound: DropSound
    @ObservationIgnored private var clock: Task<Void, Never>?
    @ObservationIgnored private var onLanding: (@MainActor () -> Void)?

    init(sound: DropSound = DropSound()) { self.sound = sound }

    /// What to draw for this goal instead of its present figures, or nil.
    func old(for id: Goal.ID) -> GoalProgress? { old?.id == id ? old : nil }

    /// This goal's water needs a new picture for every frame.
    func isMoving(for id: Goal.ID) -> Bool { start != nil && old?.id == id }

    /// How long the drop has been falling, or nil.
    func time(at date: Date) -> TimeInterval? { stop ?? start.map { date.timeIntervalSince($0) } }

    /// Reads the sound's file while the amount is being typed, so that "Ekle" doesn't wait for it.
    func getReady() { if sound.isOn { sound.load() } }

    /// Before the change is saved. A moment that still plays is finished first.
    func hold(_ progress: GoalProgress) {
        finish()
        old = progress
        hasLanded = false
        sound.prepare()
    }

    /// Lets the drop fall, if something is held.
    /// - Parameters:
    ///   - fading: Reduce Motion is on: the scenes crossfade, and sound and haptic come at the start.
    ///   - landed: called once, when the numbers change.
    func play(fading: Bool, landed: @escaping @MainActor () -> Void) {
        guard old != nil, !isPlaying else { return }
        start = Date()
        onLanding = landed
        clock = Task { [weak self] in
            if !fading {
                try? await Task.sleep(for: .seconds(Moment.landing), tolerance: .zero)
                guard !Task.isCancelled else { return }
            }
            self?.land()
            try? await Task.sleep(for: .seconds(fading ? Moment.fade : Moment.end - Moment.landing), tolerance: .zero)
            guard !Task.isCancelled else { return }
            self?.rest()
        }
    }

    /// `-moment 380`: what is held stands still at this time, silently, until a tap finishes it.
    func stand(at time: TimeInterval) {
        guard old != nil, !isPlaying else { return }
        stop = time
        hasLanded = time >= Moment.landing
    }

    /// The second tap: everything that is still to come happens now.
    func finish() {
        guard isPlaying else { return }
        clock?.cancel()
        land()
        rest()
    }

    /// Shows the present figures again without a sound, whatever was held or playing: the change wasn't saved,
    /// or the person no longer looks at the water (ADR-0021).
    func settle() {
        clock?.cancel()
        onLanding = nil
        rest()
    }

    private func land() {
        guard let onLanding else { return }
        self.onLanding = nil
        hasLanded = true
        landings += 1
        sound.play()
        onLanding()
    }

    private func rest() {
        clock = nil
        start = nil
        stop = nil
        old = nil
    }
}
