import Foundation
import Observation

/// What belongs to this phone and not to the ledger. Kept in `UserDefaults`, in no backup.
@MainActor @Observable
final class DeviceSettings {
    /// How long before an instalment its reminder comes.
    enum ReminderLead: Int, CaseIterable, Identifiable {
        case sameDay = 0, dayBefore = 1, threeDaysBefore = 3
        var id: Int { rawValue }
        var days: Int { rawValue }
    }

    /// Ask for Face ID before showing anything. Off at first.
    var isLockOn: Bool {
        didSet {
            defaults.set(isLockOn, forKey: Key.lock)
            if isLockOn != oldValue { lockChanged() }
        }
    }
    /// The drip when money lands in a goal. On at first. `DropSound` reads the same key.
    var isDropSoundOn: Bool { didSet { defaults.set(isDropSoundOn, forKey: DropSound.settingKey) } }
    /// Reminders of instalments. Off at first.
    var areRemindersOn: Bool { didSet { defaults.set(areRemindersOn, forKey: Key.reminders) } }
    var reminderLead: ReminderLead { didSet { defaults.set(reminderLead.rawValue, forKey: Key.reminderLead) } }

    /// Somebody turned this app's notifications off in iOS's settings. Not stored: it is asked again whenever the
    /// app comes to the front.
    var areNotificationsOff = false
    /// The reminders are on and none will come.
    var areRemindersBlocked: Bool { areRemindersOn && areNotificationsOff }

    /// The widgets hide amounts while the lock is on, so they have to hear of it.
    @ObservationIgnored var lockChanged: @MainActor () -> Void = {}
    @ObservationIgnored private let defaults: UserDefaults

    private enum Key {
        static let lock = "lock", reminders = "reminders", reminderLead = "reminderLead"
    }

    init(_ defaults: UserDefaults) {
        self.defaults = defaults
        isLockOn = defaults.bool(forKey: Key.lock)
        isDropSoundOn = defaults.object(forKey: DropSound.settingKey) == nil || defaults.bool(forKey: DropSound.settingKey)
        areRemindersOn = defaults.bool(forKey: Key.reminders)
        reminderLead = (defaults.object(forKey: Key.reminderLead) as? Int).flatMap(ReminderLead.init(rawValue:)) ?? .dayBefore
    }
}
