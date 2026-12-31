import Foundation
import MoneyCore
import Testing
import UserNotifications
@testable import Sip

/// Which days get a reminder. That iOS shows them needs an iPhone.
struct ReminderTests {
    private let today = Day(year: 2026, month: 12, day: 29)!

    private func plan(_ ledger: Ledger, _ day: Day, _ lead: DeviceSettings.ReminderLead = .dayBefore, isPastHour: Bool = false) -> ReminderPlan {
        ReminderPlan(ledger, today: day, lead: lead, isPastHour: isPastHour)
    }

    // covers: FR-NTF-001
    @Test func oneReminderForEachDay() throws {
        let first = try #require(plan(.sample(today: today), today).reminders.first)
        #expect(first.day == Day(year: 2027, month: 1, day: 10)!)
        #expect(first.count == 3)
        #expect(first.shown == Day(year: 2027, month: 1, day: 9)!)
    }

    /// An instalment due today counts as paid, but its reminder at ten hasn't come yet.
    // covers: FR-NTF-001
    @Test func todaysReminderSurvivesAnEarlyStart() {
        let due = Day(year: 2027, month: 1, day: 10)!, ledger = Ledger.sample(today: today)
        #expect(plan(ledger, due, .sameDay).reminders.first?.day == due)
        #expect(plan(ledger, due, .sameDay, isPastHour: true).reminders.first?.day != due)
    }

    // covers: FR-NTF-001
    @Test func iOSKeepsNoMoreThanSixtyFour() {
        var ledger = Ledger()
        for day in 1...28 {
            ledger.put(Debt(name: "Plan \(day)", count: 24, monthly: 1, firstPayment: Day(year: 2027, month: 1, day: day)!))
        }
        #expect(plan(ledger, today).reminders.count == ReminderPlan.limit)
    }

    // covers: FR-NTF-001
    @Test func nothingLeftMeansNoReminder() {
        #expect(plan(Ledger(), today).reminders.isEmpty)
    }

    /// The switch can be on while notifications were turned off in iOS's settings.
    // covers: FR-NTF-001
    @Test func theSettingsSayWhenIOSBlocksThem() {
        #expect(Reminders.needsPermission(isOn: true, isBlocked: true, wasRefused: false))
        #expect(Reminders.needsPermission(isOn: false, isBlocked: true, wasRefused: true))
        #expect(!Reminders.needsPermission(isOn: false, isBlocked: true, wasRefused: false), "nobody asked for reminders")
        #expect(!Reminders.needsPermission(isOn: true, isBlocked: false, wasRefused: true), "allowed again")
    }
}

/// Where a reminder and a widget lead. That iOS calls the delegate needs an iPhone.
@MainActor
struct AskedTabTests {
    /// iOS holds the delegate weakly, so it is gone if the app doesn't keep it.
    // covers: FR-NTF-001
    @Test func theAppAnswersToItsReminders() {
        #expect(UNUserNotificationCenter.current().delegate is ReminderDelegate)
        #expect(ReminderDelegate.whileOpen.contains(.banner))
    }

    /// The words that the widgets send are names of tabs, and nothing else moves the app.
    // covers: FR-WID-001
    @Test func aWidgetsLinkAsksForItsTab() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let model = AppModel(store: LedgerStore(folder: folder), defaults: UserDefaults(suiteName: UUID().uuidString)!,
                             showsSample: true, publish: { _ in true })
        for (word, tab) in [("hedef", AppTab.goal), ("ozet", .summary), ("borc", .debts)] {
            model.askedTab = nil
            model.follow(try #require(WidgetLink.url(word)))
            #expect(model.askedTab == tab)
        }
        model.askedTab = nil
        for other in ["sip:yok", "https://example.com/borc"] { model.follow(try #require(URL(string: other))) }
        #expect(model.askedTab == nil)
    }
}
