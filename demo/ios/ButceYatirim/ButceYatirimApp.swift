import SwiftUI

@main
struct ButceYatirimApp: App {
    @State private var depo = Depo()

    var body: some Scene {
        WindowGroup {
            AnaEkran()
                .environment(depo)
                .environment(\.locale, Locale(identifier: "tr_TR"))
        }
    }
}
