import MoneyCore
import SwiftUI

/// Which field is wrong, and which one should take the keyboard next. One for each open form.
@MainActor @Observable
final class FormFocus {
    private(set) var problem: FieldProblem?
    /// The field that should take the keyboard. It answers with `take(_:)` as soon as it is on screen.
    private(set) var wanted: FormField?
    /// The form did its work and is closing. A second tap while it does would write a deleted record back.
    @ObservationIgnored var isDone = false

    init(startsAt field: FormField? = nil) { wanted = field }

    func point(at problem: FieldProblem) {
        self.problem = problem
        wanted = problem.field
    }

    /// The message goes when the field changes.
    func edited(_ field: FormField) {
        if problem?.field == field { problem = nil }
    }

    func take(_ field: FormField) -> Bool {
        guard wanted == field else { return false }
        wanted = nil
        return true
    }

    func reason(for field: FormField) -> FieldProblem.Reason? {
        problem?.field == field ? problem?.reason : nil
    }
}

extension View {
    /// The frame every form shares, for the `Form` inside a form's own `NavigationStack`: the title,
    /// "Vazgeç" and "Kaydet", the first wrong field, and the alert for a change that couldn't be saved.
    ///
    /// - Parameters:
    ///   - hasChanges: something would be lost. Then a swipe doesn't close the form and "Vazgeç" asks.
    ///   - startsAt: the field that has the keyboard when the form opens.
    ///   - onSaved: called once, after the change is on the disk and before the form closes.
    ///   - edit: reads the form. Returns the change to the ledger, or throws the first problem.
    func formPage(_ title: LocalizedStringKey, hasChanges: Bool, startsAt field: FormField? = nil,
                  onSaved: @escaping @MainActor () -> Void = {},
                  edit: @escaping @MainActor () throws(FieldProblem) -> (inout Ledger) -> Void) -> some View {
        modifier(FormPage(title: title, hasChanges: hasChanges, startsAt: field, onSaved: onSaved, edit: edit))
    }
}

private struct FormPage: ViewModifier {
    let title: LocalizedStringKey
    let hasChanges: Bool
    let onSaved: @MainActor () -> Void
    let edit: @MainActor () throws(FieldProblem) -> (inout Ledger) -> Void
    @State private var focus: FormFocus
    @State private var failure: AppModel.SaveProblem?
    @State private var asksToDiscard = false
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    init(title: LocalizedStringKey, hasChanges: Bool, startsAt field: FormField?, onSaved: @escaping @MainActor () -> Void,
         edit: @escaping @MainActor () throws(FieldProblem) -> (inout Ledger) -> Void) {
        self.title = title
        self.hasChanges = hasChanges
        self.onSaved = onSaved
        self.edit = edit
        _focus = State(initialValue: FormFocus(startsAt: field))
    }

    func body(content: Content) -> some View {
        ScrollViewReader { scroll in
            content
                .scrollDismissesKeyboard(.interactively)
                // A row that is off the screen doesn't exist yet, so it can't take the keyboard before this.
                .onChange(of: focus.problem) {
                    if let field = focus.problem?.field { scroll.scrollTo(field, anchor: .center) }
                }
        }
        .environment(focus)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Vazgeç") { if hasChanges { asksToDiscard = true } else { dismiss() } }
                    .confirmationDialog("Yazdıkların silinsin mi?", isPresented: $asksToDiscard, titleVisibility: .visible) {
                        Button("Sil", role: .destructive) { dismiss() }
                        Button("Yazmaya devam et", role: .cancel) {}
                    }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Kaydet", action: save)
            }
        }
        .interactiveDismissDisabled(hasChanges)
        .saveProblemAlert($failure)
    }

    private func save() {
        if focus.isDone { return }
        do throws(FieldProblem) {
            let change = try edit()
            if model.change(change) {
                focus.isDone = true
                onSaved()
                dismiss()
            } else {
                failure = model.takeSaveProblem()
            }
        } catch {
            focus.point(at: error)
            announce(error.reason.text(NumberFormat(language: model.language)))
        }
    }

    /// The keyboard moves at the same moment, and VoiceOver would talk about that instead.
    private func announce(_ message: String) {
        var announcement = AttributedString(message)
        announcement.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(announcement).post()
    }
}

/// The last row of an existing record. It deletes at once, because it can be undone (ADR-0023).
struct DeleteRow: View {
    var title: LocalizedStringKey = "Sil"
    /// Returns whether it was deleted.
    let delete: @MainActor (AppModel) -> Bool
    @State private var failure: AppModel.SaveProblem?
    @Environment(AppModel.self) private var model
    @Environment(FormFocus.self) private var focus
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Section {
            Button(role: .destructive) {
                if focus.isDone { return }
                if delete(model) {
                    focus.isDone = true
                    dismiss()
                } else {
                    failure = model.takeSaveProblem()
                }
            } label: {
                Text(title).foregroundStyle(Palette.kotu).frame(maxWidth: .infinity)
            }
            .saveProblemAlert($failure)
        }
    }
}
