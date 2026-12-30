import MoneyCore
import SwiftUI

/// Which field is wrong, and which one should take the keyboard next. One for each open form.
@MainActor @Observable
final class FormFocus {
    private(set) var problem: FieldProblem?
    /// The field that should take the keyboard. It answers with `take(_:)` as soon as it is on screen.
    private(set) var wanted: FormField?
    /// The field that has the keyboard.
    private(set) var current: FormField?
    /// The form did its work and is closing. A second tap while it does would write a deleted record back.
    @ObservationIgnored var isDone = false
    /// Something is typed that isn't in the ledger. The page keeps it up to date.
    @ObservationIgnored var hasChanges = false
    /// Closing the form now would lose something.
    var holdsTypedText: Bool { hasChanges && !isDone }

    init(startsAt field: FormField? = nil) { wanted = field }

    func point(at problem: FieldProblem) {
        self.problem = problem
        wanted = problem.field
    }

    /// The message goes when the field changes.
    func edited(_ field: FormField) {
        if problem?.field == field { problem = nil }
    }

    func move(to field: FormField) { wanted = field }

    func keyboard(isAt field: FormField, _ isThere: Bool) {
        if isThere { current = field } else if current == field { current = nil }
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
    ///   - hasChanges: something would be lost. Then "Vazgeç" and pulling the sheet down ask first.
    ///   - startsAt: the field that has the keyboard when the form opens.
    ///   - fields: what can be typed in, from top to bottom. With more than one there are arrows and "Bitti" above
    ///     the keyboard, because the number pad has no key that goes on.
    ///   - edit: reads the form. Returns the change to the ledger, or throws the first problem.
    func formPage(_ title: LocalizedStringKey, hasChanges: Bool, startsAt field: FormField? = nil, fields: [FormField] = [],
                  edit: @escaping @MainActor () throws(FieldProblem) -> (inout Ledger) -> Void) -> some View {
        modifier(FormPage(title: title, hasChanges: hasChanges, startsAt: field, fields: fields, edit: edit))
    }
}

private struct FormPage: ViewModifier {
    let title: LocalizedStringKey
    let hasChanges: Bool
    let fields: [FormField]
    let edit: @MainActor () throws(FieldProblem) -> (inout Ledger) -> Void
    @State private var focus: FormFocus
    @State private var failure: AppModel.SaveProblem?
    @State private var asksToDiscard = false
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    init(title: LocalizedStringKey, hasChanges: Bool, startsAt field: FormField?, fields: [FormField],
         edit: @escaping @MainActor () throws(FieldProblem) -> (inout Ledger) -> Void) {
        self.title = title
        self.hasChanges = hasChanges
        self.fields = fields
        self.edit = edit
        _focus = State(initialValue: FormFocus(startsAt: field))
    }

    func body(content: Content) -> some View {
        ScrollViewReader { scroll in
            content
                .scrollDismissesKeyboard(.interactively)
                // A row that is off the screen doesn't exist yet, so it can't take the keyboard before this.
                .onChange(of: focus.wanted) { _, field in
                    if let field { scroll.scrollTo(field, anchor: focus.problem?.field == field ? .center : nil) }
                }
        }
        .environment(focus)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Vazgeç") { if hasChanges { asksToDiscard = true } else { dismiss() } }
                    .confirmationDialog("Yazdıkların silinsin mi?", isPresented: $asksToDiscard, titleVisibility: .visible) {
                        // Not "Sil", which deletes the record at the end of this form.
                        Button("Yazdıklarımı sil", role: .destructive) {
                            focus.isDone = true
                            dismiss()
                        }
                        Button("Yazmaya devam et", role: .cancel) {}
                    }
            }
            ToolbarItem(placement: .confirmationAction) {
                ConfirmButton("Kaydet", action: save)
            }
            if fields.count > 1 {
                ToolbarItemGroup(placement: .keyboard) {
                    arrow("Önceki", systemImage: "chevron.up", by: -1)
                    arrow("Sonraki", systemImage: "chevron.down", by: 1)
                    Spacer()
                    Button("Bitti") {
                        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                    }
                }
            }
        }
        .interactiveDismissDisabled(hasChanges)
        .onPullDown(isWatched: hasChanges) { asksToDiscard = true }
        .onChange(of: hasChanges, initial: true) { _, hasChanges in
            focus.hasChanges = hasChanges
            model.formInFront = focus
        }
        .saveProblemAlert($failure)
    }

    private func arrow(_ title: LocalizedStringKey, systemImage: String, by step: Int) -> some View {
        let next = FormField.neighbour(of: focus.current, by: step, in: fields)
        return Button(title, systemImage: systemImage) { if let next { focus.move(to: next) } }
            .labelStyle(.iconOnly)
            .disabled(next == nil)
    }

    private func save() {
        if focus.isDone { return }
        do throws(FieldProblem) {
            let change = try edit()
            if model.change(change) {
                focus.isDone = true
                dismiss()
            } else {
                failure = model.takeSaveProblem()
            }
        } catch {
            focus.point(at: error)
            AccessibilityNotification.Announcement(urgent: error.reason.text(NumberFormat(language: model.language))).post()
        }
    }
}

extension AccessibilityNotification.Announcement {
    /// For a moment when the focus moves too, and VoiceOver would talk about that instead.
    init(urgent message: String) {
        var announcement = AttributedString(message)
        announcement.accessibilitySpeechAnnouncementPriority = .high
        self.init(announcement)
    }
}

/// The button that does what a sheet is for. On iOS 26 it is filled, because "Vazgeç" is the same capsule beside it.
struct ConfirmButton: View {
    private let title: LocalizedStringKey
    private let action: @MainActor () -> Void
    @Environment(\.isEnabled) private var isEnabled

    init(_ title: LocalizedStringKey, action: @escaping @MainActor () -> Void) {
        self.title = title
        self.action = action
    }

    var body: some View {
        if #available(iOS 26, *) {
            // In dark mode gol is light, and iOS would write white on it.
            Button(action: action) { Text(title).foregroundStyle(isEnabled ? Palette.golUstu : Palette.ikincil) }
                .buttonStyle(.glassProminent)
                .tint(Palette.gol)
        } else {
            Button(title, action: action)
        }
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
