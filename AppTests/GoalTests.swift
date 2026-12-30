import Foundation
import MoneyCore
import SwiftUI
import Testing
@testable import Sip

private let today = Day("2026-12-29")!

private func progress(price: Decimal, saved: Decimal, monthly: Decimal = 0) -> GoalProgress {
    var ledger = Ledger()
    ledger.goal = Goal(name: "Örnek", price: price, monthlySaving: monthly, saved: saved)
    return ledger.goalProgress
}

/// What the lake says under the percentage.
struct GoalForecastTests {
    // covers: FR-GOL-002, FR-SUM-003
    @Test func theSampleIsReachedInJuly2030() {
        let forecast = GoalForecast(Ledger.sample(today: today).goalProgress, today: today)
        #expect(forecast == .expected(in: Month(year: 2030, month: 7), after: MonthSpan(months: 43)))
        #expect(forecast.duration(in: .turkish) == "3 yıl 7 ay")
    }

    // covers: FR-GOL-002
    @Test func withoutAMonthlySavingThereIsNoDate() {
        #expect(GoalForecast(progress(price: 1000, saved: 10), today: today) == .noSaving)
    }

    // covers: FR-GOL-002
    @Test func ninetyNineYearsIsTheLongestDate() {
        let years99 = GoalForecast(progress(price: 1188, saved: 0, monthly: 1), today: today)
        #expect(years99 == .expected(in: Month(year: 2125, month: 12), after: MonthSpan(months: 1188)))
        #expect(GoalForecast(progress(price: 1189, saved: 0, monthly: 1), today: today) == .tooLong)
        // MoneyCore gives no time at all beyond a thousand years.
        #expect(GoalForecast(progress(price: 1_000_000, saved: 0, monthly: 1), today: today) == .tooLong)
    }

    // covers: FR-GOL-001, FR-LAK-001
    @Test func aReachedGoalHasNoDateWhateverIsSavedMonthly() {
        #expect(GoalForecast(progress(price: 1000, saved: 1000), today: today) == .reached)
        #expect(GoalForecast(progress(price: 1000, saved: 1042, monthly: 5), today: today) == .reached)
        #expect(GoalForecast(progress(price: 1000, saved: Decimal(string: "999.99")!, monthly: 5), today: today) != .reached)
    }

    // covers: FR-GOL-002
    @Test func theSliderTriesAnotherSaving() {
        let sample = Ledger.sample(today: today).goalProgress
        let forecast = GoalForecast(sample, saving: 24_000, today: today)
        #expect(forecast == .expected(in: Month(year: 2028, month: 10), after: MonthSpan(months: 22)))
    }
}

/// The numbers and the water during the moment.
struct GoalPictureTests {
    private let old = progress(price: 1000, saved: 400), now = progress(price: 1000, saved: 500)

    // covers: FR-LAK-004
    @Test func atRestItShowsThePresent() {
        let picture = GoalPicture(now: now, old: nil, time: nil, fades: false)
        #expect(picture.shown == now && picture.drop == nil && picture.fading == nil)
    }

    // covers: FR-LAK-004
    @Test func behindTheClosingSheetItStillShowsTheOldFigures() {
        for fades in [true, false] {
            let picture = GoalPicture(now: now, old: old, time: nil, fades: fades)
            #expect(picture.shown == old && picture.drop == nil && picture.fading == nil)
        }
    }

    // covers: FR-LAK-004
    @Test func theNumbersChangeWhenTheDropLands() {
        func shown(_ time: TimeInterval) -> GoalProgress { GoalPicture(now: now, old: old, time: time, fades: false).shown }
        #expect(shown(0) == old)
        #expect(shown(0.379) == old)
        #expect(shown(0.38) == now)
        #expect(shown(0.98) == now)
        #expect(GoalPicture(now: now, old: old, time: 0.98, fades: false).drop?.level == now.level.fraction)
    }

    // covers: NFR-A11Y-004
    @Test func withReduceMotionNothingFallsAndTheOldPictureFadesOut() {
        let start = GoalPicture(now: now, old: old, time: 0, fades: true)
        #expect(start.shown == now && start.drop == nil)
        #expect(start.fading == GoalPicture.Fading(old: old, opacity: 1))
        #expect(GoalPicture(now: now, old: old, time: 0.25, fades: true).fading?.opacity == 0)
    }
}

@MainActor
private final class Counter { var count = 0 }

/// The player's steps. The clock is the real one, so only the order is checked, not the milliseconds.
@MainActor
struct DropPlayerTests {
    private let player: DropPlayer
    private let old = progress(price: 1000, saved: 400)

    init() throws {
        let defaults = try #require(UserDefaults(suiteName: "DropPlayerTests"))
        defaults.set(false, forKey: DropSound.settingKey)
        player = DropPlayer(sound: DropSound(defaults: defaults))
    }

    private func waitUntil(_ isDone: () -> Bool) async throws {
        for _ in 0..<1000 where !isDone() { try await Task.sleep(for: .milliseconds(20)) }
        try #require(isDone(), "it never happened")
    }

    // covers: FR-LAK-004
    @Test func itLandsOnceAndComesToRest() async throws {
        let landed = Counter()
        player.hold(old)
        #expect(player.old(for: Goal.mainID) == old && !player.isPlaying)
        #expect(player.old(for: "another goal") == nil)
        player.play(fading: false) { landed.count += 1 }
        #expect(player.isPlaying && landed.count == 0)
        try await waitUntil { !player.isPlaying }
        #expect(landed.count == 1 && player.landings == 1 && player.hasLanded && player.old == nil)
    }

    // covers: FR-LAK-004
    @Test func aSecondTapLandsItAtOnceAndOnlyOnce() async throws {
        let landed = Counter()
        player.hold(old)
        player.play(fading: false) { landed.count += 1 }
        player.finish()
        #expect(landed.count == 1 && !player.isPlaying && player.old == nil)
        player.finish()
        try await Task.sleep(for: .milliseconds(600))
        #expect(landed.count == 1 && player.landings == 1)
    }

    // covers: NFR-A11Y-004
    @Test func withReduceMotionItLandsAndComesToRestToo() async throws {
        let landed = Counter()
        player.hold(old)
        player.play(fading: true) { landed.count += 1 }
        try await waitUntil { !player.isPlaying }
        #expect(landed.count == 1)
    }

    // covers: FR-LAK-004
    @Test func nothingPlaysWhenNothingWasSaved() {
        player.play(fading: false) { Issue.record("nothing was held") }
        #expect(!player.isPlaying)
        player.hold(old)
        player.settle()
        player.play(fading: false) { Issue.record("the change wasn't saved") }
        #expect(!player.isPlaying && player.old == nil && player.landings == 0)
    }

    // covers: FR-LAK-004
    @Test func addingAgainFinishesTheDropThatStillFalls() {
        let landed = Counter()
        player.hold(old)
        player.play(fading: false) { landed.count += 1 }
        let next = progress(price: 1000, saved: 500)
        player.hold(next)
        #expect(landed.count == 1 && !player.isPlaying && !player.hasLanded)
        #expect(player.old == next)
    }

    // covers: FR-LAK-004
    @Test func itIsSilentWhenThePersonLooksAwayDuringTheFall() async throws {
        player.hold(old)
        player.play(fading: false) { Issue.record("it landed on water that nobody sees") }
        player.settle()
        #expect(!player.isPlaying && player.old == nil)
        try await Task.sleep(for: .milliseconds(600))
        #expect(player.landings == 0)
    }

    // covers: FR-LAK-004
    @Test func lookingAwayInOneMomentDoesNotDisturbTheNext() async throws {
        let landed = Counter()
        player.hold(old)
        player.play(fading: false) { Issue.record("the first one was left") }
        player.settle()
        player.hold(old)
        player.play(fading: false) { landed.count += 1 }
        try await waitUntil { !player.isPlaying }
        #expect(landed.count == 1 && player.landings == 1)
    }

    // covers: FR-LAK-004
    @Test func aStoppedMomentStandsUntilATapAndMakesNoSound() {
        player.stand(at: 0.56)
        #expect(!player.isPlaying, "nothing is held")
        player.hold(old)
        player.stand(at: 0.56)
        #expect(player.isPlaying && player.hasLanded && !player.isMoving(for: old.id))
        #expect(player.time(at: .distantFuture) == 0.56)
        player.finish()
        #expect(!player.isPlaying && player.landings == 0 && player.time(at: .now) == nil)
    }

    // covers: FR-LAK-004
    @Test func onlyTheGoalThatGotTheMoneyMoves() {
        player.hold(old)
        #expect(!player.isMoving(for: old.id), "the sheet is still closing")
        player.play(fading: false) {}
        #expect(player.isMoving(for: old.id) && !player.isMoving(for: "another goal"))
        player.settle()
    }
}

struct TabTintTests {
    // covers: NFR-A11Y-001
    @Test func onlyTheTabOverTheWaterHasTheNeighboursColour() {
        #expect(AppTab.goal.labelTint == Color.primary)
        for tab in AppTab.allCases where tab != .goal { #expect(tab.labelTint == Palette.gol) }
    }
}
