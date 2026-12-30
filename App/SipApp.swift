import AppIntents
import MoneyCore
import SwiftUI

@main
struct SipApp: App {
    @State private var model: AppModel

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
    }

    var body: some Scene {
        WindowGroup {
            LockGate { RootView() }
                .environment(model)
                .followsSystem(model)
                .schedulesReminders(model)
                .tellsSiriTheCategories(model)
                .stillWhenAsked()
        }
    }
}
