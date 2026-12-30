import AppIntents
import MoneyCore
import SwiftUI
import UserNotifications

@main
struct SipApp: App {
    @State private var model: AppModel
    private let reminders: ReminderDelegate

    init() {
        let options = LaunchOptions.current
        let fixed = options.today.map { text -> Day in
            guard let day = Day(text) else { fatalError("-today \(text): needs a day such as 2026-12-29") }
            return day
        }
        let model = AppModel(showsSample: options.sample, clock: { fixed ?? Day(Date()) })
        _model = State(initialValue: model)
        // Siri and Shortcuts change records through the same model (ADR-0100).
        AppDependencyManager.shared.add { model }
        // Before the app has started: iOS hands over the tap that opened it only then.
        reminders = ReminderDelegate { model.askedTab = .debts }
        UNUserNotificationCenter.current().delegate = reminders
    }

    var body: some Scene {
        WindowGroup {
            LockGate { RootView() }
                .environment(model)
                // A tap on a widget. Outside the lock, so that it isn't lost while the app is locked.
                .onOpenURL { url in
                    if let asked = WidgetLink.tab(in: url).flatMap(AppTab.init(rawValue:)) { model.askedTab = asked }
                }
                .followsSystem(model)
                .schedulesReminders(model)
                .tellsSiriTheCategories(model)
                .stillWhenAsked()
        }
    }
}
