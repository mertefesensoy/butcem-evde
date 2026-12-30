import SwiftUI

extension View {
    /// Keeps the model up to date with the phone: midnight, a new time zone, the app coming back, and the
    /// moment the phone is unlocked. Once, on the root view.
    func followsSystem(_ model: AppModel) -> some View { modifier(FollowsSystem(model: model)) }
}

private struct FollowsSystem: ViewModifier {
    let model: AppModel
    @Environment(\.scenePhase) private var phase

    func body(content: Content) -> some View {
        content
            .onChange(of: phase) { if phase == .active { model.refresh() } }
            // Midnight, a clock that was set, another time zone.
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in model.refresh() }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.protectedDataDidBecomeAvailableNotification)) { _ in model.refresh() }
    }
}
