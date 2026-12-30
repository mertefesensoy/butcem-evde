import SwiftUI
import UIKit

extension View {
    /// Calls `onPull` when somebody pulls down a sheet that stays open because of `interactiveDismissDisabled`.
    ///
    /// UIKit says so to the sheet's delegate, and SwiftUI passes it on to nobody. While `isWatched` is true a delegate
    /// stands in front of SwiftUI's own and hands everything on to it. Put it inside the sheet.
    func onPullDown(isWatched: Bool, perform onPull: @escaping @MainActor () -> Void) -> some View {
        background { PullDown(isWatched: isWatched, onPull: onPull).accessibilityHidden(true) }
    }
}

private struct PullDown: UIViewControllerRepresentable {
    let isWatched: Bool
    let onPull: @MainActor () -> Void

    func makeCoordinator() -> PullDownWatcher { PullDownWatcher() }

    func makeUIViewController(context: Context) -> UIViewController {
        let controller = UIViewController()
        controller.view.backgroundColor = .clear
        controller.view.isUserInteractionEnabled = false
        return controller
    }

    func updateUIViewController(_ controller: UIViewController, context: Context) {
        context.coordinator.onPull = onPull
        if isWatched { context.coordinator.watch(controller.sheetAround) } else { context.coordinator.stop() }
    }

    static func dismantleUIViewController(_ controller: UIViewController, coordinator: PullDownWatcher) { coordinator.stop() }
}

private final class PullDownWatcher: NSObject, UIAdaptivePresentationControllerDelegate {
    var onPull: @MainActor () -> Void = {}
    private weak var sheet: UIPresentationController?
    private weak var original: (any UIAdaptivePresentationControllerDelegate)?

    func watch(_ sheet: UIPresentationController?) {
        guard let sheet, sheet.delegate !== self else { return }
        original = sheet.delegate
        self.sheet = sheet
        sheet.delegate = self
    }

    /// SwiftUI's delegate is back, unless somebody else has taken the place meanwhile.
    func stop() {
        if let sheet, sheet.delegate === self { sheet.delegate = original }
        sheet = nil
    }

    func presentationControllerDidAttemptToDismiss(_ controller: UIPresentationController) {
        original?.presentationControllerDidAttemptToDismiss?(controller)
        onPull()
    }

    // What SwiftUI needs to know that a sheet has closed.
    func presentationControllerShouldDismiss(_ controller: UIPresentationController) -> Bool {
        original?.presentationControllerShouldDismiss?(controller) ?? true
    }
    func presentationControllerWillDismiss(_ controller: UIPresentationController) { original?.presentationControllerWillDismiss?(controller) }
    func presentationControllerDidDismiss(_ controller: UIPresentationController) { original?.presentationControllerDidDismiss?(controller) }
}

private extension UIViewController {
    /// What presents the sheet this controller is in. Only the outermost controller is asked: any other one would
    /// make itself a new presentation controller.
    var sheetAround: UIPresentationController? {
        var outermost = self
        while let parent = outermost.parent { outermost = parent }
        return outermost.presentingViewController == nil ? nil : outermost.presentationController
    }
}
