import Foundation
import MoneyCore
import Testing
@testable import Sip

/// Which days a widget is drawn for, and when it stops trusting its figures.
struct WidgetEntryTests {
    private let today = Day(year: 2026, month: 12, day: 29)!
    private var now: Date { today.date() }

    // covers: FR-WID-001
    @Test func aTimelineChangesOnPaymentDays() {
        let snapshot = WidgetSnapshot(.sample(today: today), today: today)
        let entries = SnapshotEntry.timeline(for: snapshot, from: now)
        #expect(entries.first?.date == now)
        #expect(entries.map(\.day) == entries.map(\.day).sorted())
        #expect(entries.contains { $0.day == Day(year: 2027, month: 1, day: 10)! && $0.snapshot != nil })
        // The last entry asks to open the app, because the snapshot knows no later instalments.
        #expect(entries.last?.day == snapshot.lastDay.adding(days: 1))
        #expect(entries.last?.snapshot == nil)
    }

    // covers: FR-WID-001
    @Test func anInstalmentLeavesTheDebtOnItsDay() throws {
        let snapshot = WidgetSnapshot(.sample(today: today), today: today)
        let before = try #require(snapshot.remainingDebt(on: today)), after = try #require(snapshot.remainingDebt(on: Day(year: 2027, month: 1, day: 10)!))
        #expect(before == 70_100)
        // 70.100 less the 8.150 of 10 January. Written out: inside #expect a sum of two literals is an Int, and
        // the comparison with a Decimal is then false even for the same number.
        #expect(after == 61_950)
        #expect(snapshot.netWorth(on: today) == 214_400)
    }

    // covers: FR-WID-001
    @Test func withoutASnapshotItAsksToOpenTheApp() {
        #expect(SnapshotEntry.timeline(for: nil, from: now).map(\.snapshot) == [nil])
    }

    // covers: FR-WID-001
    @Test func aLinkNamesItsTab() throws {
        let url = try #require(WidgetLink.url("borc"))
        #expect(WidgetLink.tab(in: url).flatMap(AppTab.init(rawValue:)) == .debts)
    }
}
