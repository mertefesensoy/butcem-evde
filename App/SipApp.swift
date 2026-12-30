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
        _model = State(initialValue: AppModel(showsSample: options.sample, clock: { fixed ?? Day(Date()) }))
    }

    var body: some Scene {
        WindowGroup {
            LockGate { RootView() }
                .environment(model)
                .followsSystem(model)
                .stillWhenAsked()
        }
    }
}
