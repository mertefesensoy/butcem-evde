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
    /// The field that was typed in last.
    private(set) var typed: FormField?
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
        typed = field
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
    ///   - hasChanges: something would be lost. Then a swipe doesn't close the form and "Vazgeç" asks.
    ///   - startsAt: the field that has the keyboard when the form opens.
    ///   - fields: what can be typed in, from top to bottom. With more than one, arrows and "Bitti" stand above the
    ///     keyboard, because the number pad has no key that goes on.
    ///   - edit: reads the form. Returns the change to the ledger, or throws the first problem.
    ///   - warning: what saving would throw away. Then "Kaydet" asks first (ADR-0025).
    func formPage(_ title: LocalizedStringKey, hasChanges: Bool, startsAt field: FormField? = nil, warning: SaveWarning? = nil,
                  fields: [FormField] = [], edit: @escaping @MainActor () throws(FieldProblem) -> (inout Ledger) -> Void) -> some View {
        modifier(FormPage(title: title, button: "Kaydet", hasChanges: hasChanges, startsAt: field, warning: warning, fields: fields) { model throws(FieldProblem) in
            model.change(try edit())
        })
    }

    /// The same for a form that has another word than "Kaydet" or something to do around the saving.
    ///
    /// - Parameter save: reads the form and saves. Returns whether that worked, or throws the first problem.
    func formPage(_ title: LocalizedStringKey, button: LocalizedStringKey, hasChanges: Bool, startsAt field: FormField? = nil,
                  save: @escaping @MainActor (AppModel) throws(FieldProblem) -> Bool) -> some View {
        modifier(FormPage(title: title, button: button, hasChanges: hasChanges, startsAt: field, warning: nil, fields: [], save: save))
    }
}

/// The question before a save that replaces something that can't be brought back.
struct SaveWarning {
    let title: String
    let message: String
    let button: String
}

private struct FormPage: ViewModifier {
    let title: LocalizedStringKey
    let button: LocalizedStringKey
    let hasChanges: Bool
    let warning: SaveWarning?
    let fields: [FormField]
    let write: @MainActor (AppModel) throws(FieldProblem) -> Bool
    @State private var focus: FormFocus
    @State private var failure: AppModel.SaveProblem?
    @State private var asksToDiscard = false
    @State private var asksToSave = false
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    init(title: LocalizedStringKey, button: LocalizedStringKey, hasChanges: Bool, startsAt field: FormField?, warning: SaveWarning?,
         fields: [FormField], save: @escaping @MainActor (AppModel) throws(FieldProblem) -> Bool) {
        self.title = title
        self.button = button
        self.hasChanges = hasChanges
        self.warning = warning
        self.fields = fields
        write = save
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
                .onChange(of: focus.wanted) {
                    if focus.problem == nil, let field = focus.wanted { scroll.scrollTo(field) }
                }
                // iOS keeps only the digits above the keyboard. In large text the line under them, how the number was
                // read (FR-NUM-003), stays behind it, so the row goes to the upper part of the page.
                .onChange(of: focus.typed) {
                    guard typeSize.isAccessibilitySize, let field = focus.typed else { return }
                    scroll.scrollTo(field, anchor: UnitPoint(x: 0.5, y: 0.2))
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
                Button(button) { if warning == nil { save() } else { asksToSave = true } }
                    .confirmationDialog(warning?.title ?? "", isPresented: $asksToSave, titleVisibility: .visible, presenting: warning) { warning in
                        Button(warning.button, role: .destructive, action: save)
                        Button("Vazgeç", role: .cancel) {}
                    } message: {
                        Text(verbatim: $0.message)
                    }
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
            if try write(model) {
                focus.isDone = true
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

/// The last row of an existing record. It asks first (ADR-0025), and the undo bar brings it back.
struct DeleteRow: View {
    var title: LocalizedStringKey = "Sil"
    let question: DeleteQuestion
    /// Returns whether it was deleted.
    let delete: @MainActor (AppModel) -> Bool
    @State private var asks = false
    @State private var failure: AppModel.SaveProblem?
    @Environment(AppModel.self) private var model
    @Environment(FormFocus.self) private var focus
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Section {
            Button(role: .destructive) { asks = true } label: {
                Text(title).foregroundStyle(Palette.kotu).frame(maxWidth: .infinity)
            }
            .asks(question, isPresented: $asks, delete: deleteAndClose)
            .saveProblemAlert($failure)
        }
    }

    private func deleteAndClose() {
        if focus.isDone { return }
        if delete(model) {
            focus.isDone = true
            dismiss()
        } else {
            failure = model.takeSaveProblem()
        }
    }
}
