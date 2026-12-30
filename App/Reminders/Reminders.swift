import MoneyCore
import SwiftUI
import UserNotifications

/// Which reminders there should be: one for each day with instalments, never with an amount or a name, because
/// a notification can be read on a locked phone (FR-NTF-001).
struct ReminderPlan: Hashable {
    struct Reminder: Hashable {
        /// The day the instalments are due, and how many there are.
        let day: Day
        let count: Int
        /// The day the reminder comes, at ten in the morning.
        let shown: Day
    }

    static let hour = 10
    /// iOS keeps 64 waiting notifications of an app and drops the rest.
    static let limit = 60

    let reminders: [Reminder]

    /// - Parameter isPastHour: ten o'clock has passed today, so nothing can be shown today any more.
    init(_ ledger: Ledger, today: Day, lead: DeviceSettings.ReminderLead, isPastHour: Bool) {
        // From yesterday, because an instalment due today already counts as paid but still has its reminder.
        let coming = ledger.payments(after: today.adding(days: -1), through: today.adding(days: 2 * 366))
        let first = isPastHour ? today.adding(days: 1) : today
        reminders = Dictionary(grouping: coming, by: \.day)
            .map { Reminder(day: $0.key, count: $0.value.count, shown: $0.key.adding(days: -lead.days)) }
            .filter { $0.shown >= first }
            .sorted { $0.day < $1.day }
            .prefix(ReminderPlan.limit).map { $0 }
    }
}

@MainActor
enum Reminders {
    /// Asks iOS the first time; later it answers what the person chose in iOS Settings.
    static func requestPermission() async -> Bool {
        await withCheckedContinuation { answer in
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { @Sendable isGranted, _ in
                answer.resume(returning: isGranted)
            }
        }
    }

    /// Replaces everything that was waiting. An empty plan leaves nothing.
    static func schedule(_ plan: ReminderPlan?, language: Language) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        for reminder in plan?.reminders ?? [] {
            let content = UNMutableNotificationContent()
            content.title = reminder.day.longText(in: language)
            content.body = String(localized: "\(reminder.count) taksitin ödeme günü.")
            content.sound = .default
            let when = DateComponents(year: reminder.shown.year, month: reminder.shown.month, day: reminder.shown.day, hour: ReminderPlan.hour)
            center.add(UNNotificationRequest(identifier: reminder.day.text, content: content,
                                             trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)),
                       withCompletionHandler: nil)
        }
    }
}

extension View {
    /// Keeps the waiting reminders the same as the ledger and the settings. Once, on the root view.
    func schedulesReminders(_ model: AppModel) -> some View { modifier(SchedulesReminders(model: model)) }
}

private struct SchedulesReminders: ViewModifier {
    let model: AppModel

    private struct Wanted: Hashable {
        let isOn: Bool
        let plan: ReminderPlan?
    }

    func body(content: Content) -> some View {
        content.task(id: wanted) {
            guard let wanted else { return }
            Reminders.schedule(wanted.isOn ? wanted.plan : nil, language: model.language)
        }
    }

    /// Nil while the sample is open or the records can't be read: then what is waiting stays.
    private var wanted: Wanted? {
        guard !model.isSample, model.loadProblem == nil else { return nil }
        guard model.device.areRemindersOn else { return Wanted(isOn: false, plan: nil) }
        let hour = Calendar.current.component(.hour, from: .now)
        return Wanted(isOn: true, plan: ReminderPlan(model.ledger, today: model.today, lead: model.device.reminderLead,
                                                     isPastHour: hour >= ReminderPlan.hour))
    }
}
