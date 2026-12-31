import MoneyCore
import SwiftUI

extension View {
    /// What belongs to the whole app: the alerts for a change that couldn't be saved and for a file that was
    /// repaired, and how long the undo bar stays. Once, around the tabs.
    func showsUndoAndSaveProblems() -> some View { modifier(UndoAndSaveProblems()) }

    /// The bar "Market kaydı silindi, Geri al" at the bottom of this page (FR-STO-004), or "5.000 TL eklendi, Geri al"
    /// after money went into a goal (FR-GOL-005). On the list itself: around the
    /// `NavigationStack` the inset doesn't reach the list, so its last row stays under the bar, and around the
    /// `TabView` the bar would cover the tab bar.
    func showsUndoBar() -> some View { modifier(ShowsUndoBar()) }
}

extension Ledger.Deletion {
    /// What a person calls the deleted record.
    var name: String {
        switch self {
        case .transaction(let record, at: _): Self.name(of: record)
        case .asset(let asset, at: _): Self.name(of: asset)
        case .debt(let debt, at: _): Self.name(of: debt)
        case .goal(let goal, at: _): Self.name(of: goal)
        }
    }

    // The question before a deletion uses the same names (`DeleteQuestion`).

    /// The category alone would sound as if the category were gone.
    static func name(of record: LedgerTransaction) -> String { String(localized: "\(record.category.label) kaydı") }
    // An old backup can hold records without a name.
    static func name(of asset: Asset) -> String { asset.name.isEmpty ? asset.kind.label : asset.name }
    static func name(of debt: Debt) -> String { debt.name.isEmpty ? debt.kind.label : debt.name }
    static func name(of goal: Goal) -> String { goal.name.isEmpty ? String(localized: "Hedef") : goal.name }
}

private struct UndoAndSaveProblems: ViewModifier {
    @Environment(AppModel.self) private var model
    @Environment(\.undoManager) private var undoManager
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn
    @Environment(\.accessibilitySwitchControlEnabled) private var isSwitchControlOn
    /// How many deletions there were the last time: only a new one is announced.
    @State private var known = 0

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
            .task(id: model.undoRound) { await offerUndo() }
    }

    /// Runs again after every deletion, every addition and every undo; the wait for the old one is cancelled then.
    private func offerUndo() async {
        let isNew = model.deletions.count > known
        known = model.deletions.count
        if let undoManager { model.registerUndo(with: undoManager) }
        // An addition is announced with the goal's new percentage, by its page.
        if isNew, let deletion = model.offeredDeletion { AccessibilityNotification.Announcement(String(localized: "\(deletion.name) silindi. Geri alabilirsin.")).post() }
        guard model.offeredDeletion != nil || model.offeredAddition != nil else { return }
        // Whoever needs longer to reach the bar gets as long as they need.
        if isVoiceOverOn || isSwitchControlOn { return }
        do {
            try await Task.sleep(for: .seconds(10))
            model.stopOfferingUndo()
        } catch {
            // Something else happened first.
        }
    }
}

extension AppModel {
    fileprivate func undoAloud() {
        if undoLast() { AccessibilityNotification.Announcement(String(localized: "Geri alındı.")).post() }
    }

    /// For shaking the phone and for the three-finger swipe. Call it again after every change of `undoRound`.
    ///
    /// Only the last change is registered. The undo manager puts everything that is registered in one go into
    /// one group, and a single shake would bring all of it back.
    func registerUndo(with manager: UndoManager) {
        manager.removeAllActions(withTarget: self)
        guard addition != nil || !deletions.isEmpty else { return }
        manager.registerUndo(withTarget: self) { model in
            MainActor.assumeIsolated { model.undoAloud() }
        }
        manager.setActionName(addition == nil ? String(localized: "Sil") : String(localized: "Para ekle"))
    }
}

private struct ShowsUndoBar: ViewModifier {
    @Environment(AppModel.self) private var model

    func body(content: Content) -> some View {
        content.safeAreaInset(edge: .bottom, spacing: 0) {
            ZStack {
                if let addition = model.offeredAddition {
                    // As exact as it was typed.
                    let amount = NumberFormat(language: model.language).quantity(addition.amount) + " TL"
                    UndoBar(name: amount, happened: "eklendi", label: Text("\(amount.spoken) eklendi")) { model.undoAloud() }.transition(.opacity)
                } else if let deletion = model.offeredDeletion {
                    UndoBar(name: deletion.name, happened: "silindi", label: Text("\(deletion.name) silindi")) { model.undoAloud() }
                        .transition(.opacity)
                } else if CopyNotice.shared.isShown {
                    CopiedBar().transition(.opacity)
                }
            }
            // Only the bar fades: the list behind it moves as it always does.
            .animation(.easeOut(duration: 0.2), value: model.offeredDeletion)
            .animation(.easeOut(duration: 0.2), value: model.offeredAddition?.id)
            .animation(.easeOut(duration: 0.2), value: CopyNotice.shared.isShown)
        }
    }
}

/// The undo bar's quiet sister. VoiceOver has heard it already.
private struct CopiedBar: View {
    var body: some View {
        Label("Kopyalandı", systemImage: "checkmark")
            .fontWeight(.semibold)
            .padding(.horizontal, Space.standard)
            .padding(.vertical, Space.small)
            .frame(minHeight: 44)
            .background(Color(.secondarySystemGroupedBackground), in: Capsule())
            .overlay { Capsule().strokeBorder(Color(.separator), lineWidth: 0.5) }
            .padding(.bottom, Space.small)
            .accessibilityHidden(true)
    }
}

private struct UndoBar: View {
    let name: String
    let happened: LocalizedStringKey
    /// Both as one sentence, for VoiceOver.
    let label: Text
    let undo: @MainActor () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        let isLarge = typeSize.isAccessibilitySize
        let layout = isLarge ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0)) : AnyLayout(HStackLayout(spacing: Space.medium))
        let words = isLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Space.tight))
        layout {
            words {
                // Two texts, so that a long name is cut and never what happened to it.
                Text(verbatim: name).lineLimit(1).minimumScaleFactor(isLarge ? 0.6 : 1)
                Text(happened).lineLimit(1).layoutPriority(1)
            }
            .fontWeight(.semibold)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
            .accessibilityAddTraits(.isStaticText)
            Button(action: undo) {
                Text("Geri al").fontWeight(.semibold).foregroundStyle(Palette.gol).frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, Space.standard)
        .padding(.vertical, isLarge ? Space.small : 3)
        .frame(minHeight: 50)
        .background(Color(.secondarySystemGroupedBackground), in: shape)
        .overlay { shape.strokeBorder(Color(.separator), lineWidth: 0.5) }
        .padding(.horizontal, Space.standard)
        .padding(.bottom, Space.small)
    }
}
