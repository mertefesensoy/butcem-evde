import MoneyCore
import SwiftUI

extension View {
    /// What belongs to the whole app: the alerts for a change that couldn't be saved and for a file that was
    /// repaired, and how long a deletion can be undone. Once, around the tabs.
    func showsUndoAndSaveProblems() -> some View { modifier(UndoAndSaveProblems()) }

    /// The bar "Market kaydı silindi, Geri al" at the bottom of this screen (FR-STO-004). On each tab's screen, inside
    /// the `TabView`: around it, the bar would cover the tab bar.
    func showsUndoBar() -> some View { modifier(ShowsUndoBar()) }
}

extension Ledger.Deletion {
    /// What a person calls the deleted record.
    var name: String {
        switch self {
        // The category alone would sound as if the category were gone.
        case .transaction(let record, at: _): String(localized: "\(record.category.label) kaydı")
        case .asset(let asset, at: _): asset.name
        case .debt(let debt, at: _): debt.name
        case .goal(let goal, at: _): goal.name
        }
    }
}

private struct UndoAndSaveProblems: ViewModifier {
    @Environment(AppModel.self) private var model
    @Environment(\.undoManager) private var undoManager
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn
    @Environment(\.accessibilitySwitchControlEnabled) private var isSwitchControlOn

    func body(content: Content) -> some View {
        @Bindable var model = model
        content
            .saveProblemAlert($model.saveProblem)
            // Two alerts can't hang on one view.
            .background {
                Color.clear.alert("Bazı alanlar okunamadı", isPresented: Binding { model.repairs > 0 } set: { if !$0 { model.repairs = 0 } },
                                  presenting: model.repairs > 0 ? model.repairs : nil) { _ in
                    Button("Tamam", role: .cancel) {}
                } message: { count in
                    Text("\(count) alan okunamadı; yerine sıfır, boş ya da bugünün tarihi yazılmış olabilir. Kayıtlarını kontrol et. Dosyanın eski hâli telefonunda duruyor.")
                }
            }
            .task(id: model.lastDeletion) { await offerUndo() }
    }

    /// Runs again after every change of `lastDeletion`; the wait for the old one is cancelled then.
    private func offerUndo() async {
        undoManager?.removeAllActions(withTarget: model)
        guard let deletion = model.lastDeletion else { return }
        // For shaking the phone and for the three-finger swipe.
        undoManager?.registerUndo(withTarget: model) { model in
            MainActor.assumeIsolated { model.undoDeletionAloud() }
        }
        undoManager?.setActionName(String(localized: "Sil"))
        AccessibilityNotification.Announcement(String(localized: "\(deletion.name) silindi. Geri alabilirsin.")).post()
        // Whoever needs longer to reach the bar gets as long as they need.
        if isVoiceOverOn || isSwitchControlOn { return }
        do {
            try await Task.sleep(for: .seconds(10))
            model.forgetDeletion()
        } catch {
            // Something else happened first.
        }
    }
}

private extension AppModel {
    func undoDeletionAloud() {
        if undoDeletion() { AccessibilityNotification.Announcement(String(localized: "Geri alındı.")).post() }
    }
}

private struct ShowsUndoBar: ViewModifier {
    @Environment(AppModel.self) private var model

    func body(content: Content) -> some View {
        content.safeAreaInset(edge: .bottom, spacing: 0) {
            ZStack {
                if let deletion = model.lastDeletion {
                    UndoBar(name: deletion.name) { model.undoDeletionAloud() }.transition(.opacity)
                }
            }
            // Only the bar fades: the list behind it moves as it always does.
            .animation(.easeOut(duration: 0.2), value: model.lastDeletion)
        }
    }
}

private struct UndoBar: View {
    let name: String
    let undo: @MainActor () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            : AnyLayout(HStackLayout(spacing: Space.medium))
        layout {
            Text("\(name) silindi")
                .fontWeight(.semibold)
                // A name can be long, and at the largest text a few words fill the line.
                .lineLimit(typeSize.isAccessibilitySize ? 4 : 2)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: undo) {
                Text("Geri al").fontWeight(.semibold).foregroundStyle(Palette.gol).frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, Space.standard)
        .padding(.vertical, typeSize.isAccessibilitySize ? Space.small : 3)
        .frame(minHeight: 50)
        .background(Color(.secondarySystemGroupedBackground), in: shape)
        .overlay { shape.strokeBorder(Color(.separator), lineWidth: 0.5) }
        .padding(.horizontal, Space.standard)
        .padding(.bottom, Space.small)
    }
}
