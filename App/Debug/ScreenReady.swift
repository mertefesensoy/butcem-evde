import SwiftUI
import UIKit

extension View {
    /// Put this on the outermost view of a tab, once: `.ready(.summary)`.
    ///
    /// When the screen has appeared and `loaded` is true, a DEBUG build adds an invisible element with the
    /// accessibility identifier `ready` and the screen's name as its label, for the interface tests. With
    /// `-still 1` it also adds the name to `tmp/ready.txt`, which is how `scripts/ci` knows that the
    /// right screen is up: `simctl` can't see accessibility. A release build adds nothing.
    func ready(_ tab: AppTab, when loaded: Bool = true) -> some View { screenReady(tab.rawValue, loaded) }

    /// The same for a sheet, a pushed page or a full-screen state: `.ready(.newRecord)`.
    func ready(_ sheet: AppSheet, when loaded: Bool = true) -> some View { screenReady(sheet.rawValue, loaded) }

    /// Put this on the root view, once. With `-still 1` nothing is animated; with `-nokeyboard 1` no keyboard
    /// stays open.
    func stillWhenAsked() -> some View {
        #if DEBUG
        let still = LaunchOptions.current.still
        if still { UIView.setAnimationsEnabled(false) }
        if LaunchOptions.current.noKeyboard { _ = closesEveryKeyboard }
        return transaction {
            guard still else { return }
            $0.animation = nil
            $0.disablesAnimations = true
        }
        #else
        return self
        #endif
    }

    private func screenReady(_ name: String, _ loaded: Bool) -> some View {
        #if DEBUG
        return modifier(ScreenReady(name: name, loaded: loaded))
        #else
        return self
        #endif
    }
}

#if DEBUG
/// Takes the keyboard away from every field that gets it, until the app ends. A constant, so that it starts once
/// however often the root view is drawn.
@MainActor private let closesEveryKeyboard: Void = {
    _ = NotificationCenter.default.addObserver(
        forName: UITextField.textDidBeginEditingNotification, object: nil, queue: .main
    ) { _ in
        // Not at once: the field is still getting it.
        Task { @MainActor in
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
    }
}()

private struct ScreenReady: ViewModifier {
    let name: String
    let loaded: Bool
    @State private var isUp = false

    func body(content: Content) -> some View {
        content
            // An element of its own: an identifier on the content would replace those of the views inside it.
            .overlay(alignment: .topLeading) {
                if isUp {
                    Color.clear
                        .frame(width: 1, height: 1)
                        .accessibilityElement()
                        .accessibilityLabel(name)
                        .accessibilityIdentifier("ready")
                        .allowsHitTesting(false)
                }
            }
            // A task starts after the first layout, not during it.
            .task(id: loaded) {
                guard loaded else { return }
                isUp = true
                if LaunchOptions.current.still { report() }
            }
    }

    /// Adds a line, because the tab behind a sheet is ready too. The pictures script deletes the file first.
    private func report() {
        let file = FileManager.default.temporaryDirectory.appending(path: "ready.txt")
        let before = (try? String(contentsOf: file, encoding: .utf8)) ?? ""
        do {
            try (before + name + "\n").write(to: file, atomically: true, encoding: .utf8)
        } catch {
            fatalError("can't write \(file.path()): \(error)")
        }
    }
}
#endif
