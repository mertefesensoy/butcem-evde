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
}

/// What happens around a reminder. That iOS calls the delegate needs an iPhone.
@MainActor
struct ReminderDelegateTests {
    /// iOS holds the delegate weakly, so it is gone if the app doesn't keep it.
    // covers: FR-NTF-001
    @Test func theAppAnswersToItsReminders() {
        #expect(UNUserNotificationCenter.current().delegate is ReminderDelegate)
        #expect(ReminderDelegate.whileOpen.contains(.banner))
    }

    /// Somebody turned them off in iOS's settings while the switch here is on.
    // covers: FR-NTF-001
    @Test func theSettingsSayWhenNoReminderWillCome() throws {
        let defaults = try #require(UserDefaults(suiteName: "reminder-tests"))
        defaults.removePersistentDomain(forName: "reminder-tests")
        let device = DeviceSettings(defaults)
        device.areNotificationsOff = true
        #expect(!device.areRemindersBlocked, "nobody asked for reminders")
        device.areRemindersOn = true
        #expect(device.areRemindersBlocked)
        device.areNotificationsOff = false
        #expect(!device.areRemindersBlocked)
    }
}
