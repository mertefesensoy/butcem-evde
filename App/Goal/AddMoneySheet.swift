import MoneyCore
import SwiftUI

/// "Para ekle": an amount alone (FR-GOL-003), for the main goal or a further one.
struct AddMoneySheet: View {
    let goal: Goal
    /// Saves the amount and returns whether that worked.
    let save: @MainActor (Decimal) -> Bool

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    /// Room for the bar, the amount and three lines of explanation. What doesn't fit scrolls.
    @ScaledMetric(relativeTo: .body) private var height: CGFloat = 300
    /// The keypad follows the phone's region, not the app's language.
    @State private var amount = NumberField(input: NumberInput(locale: .current))
    /// What was wrong when "Ekle" was tapped. Gone when the text changes.
    @State private var problem: NumberInput.Problem?
    @State private var failure: AppModel.SaveProblem?
    /// Saved, and closing: a second tap on "Ekle" must not add the money again.
    @State private var isDone = false
    /// Goes up whenever the amount should take the keypad.
    @State private var asksForKeypad = 0

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    AddedAmount(amount: $amount, understood: understood, problem: problem.map { message($0) }, asksForKeypad: asksForKeypad)
                        .onChange(of: amount.text) { problem = nil }
                } header: {
                    if goal.id != Goal.mainID { Text(goal.name).quiet().textCase(nil) }
                } footer: {
                    if goal.id == Goal.mainID {
                        Text("Hedef hesabına nakit olarak eklenir. Başka bir hesabından aldıysan oradaki tutarı da düşür.").quiet()
                    }
                }
            }
            .navigationTitle("Para ekle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Vazgeç") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Ekle", action: add) }
            }
            .saveProblemAlert($failure)
        }
        .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.height(height)])
        // A sheet that isn't full height is glass on iOS 26, and the lake under it made the grey text unreadable.
        .presentationBackground(Color(.systemGroupedBackground))
    }

    /// "= 12.345 TL" from the first digit on (FR-NUM-003), or why it can't be read.
    private var understood: String? {
        guard !amount.isEmpty else { return nil }
        switch amount.value {
        case .success(let value): return "= \(format.quantity(value)) \(Currency.lira.rawValue)"
        case .failure(let problem): return message(problem)
        }
    }

    private var format: NumberFormat { NumberFormat(language: model.language) }

    private func message(_ problem: NumberInput.Problem) -> String {
        switch problem {
        case .empty: String(localized: "Bu alan boş.")
        case .notANumber: String(localized: "Bu, sayı olarak okunamadı. Silip yeniden yaz, 12345 gibi.")
        case .zero: String(localized: "Sıfırdan büyük bir sayı yaz.")
        case .tooLarge: String(localized: "Bu sayı çok büyük.")
        case .ambiguous(let small, let large):
            String(localized: "İki türlü okunabiliyor: \(format.quantity(small)) ya da \(format.quantity(large)). Binleri ayırmadan yaz, 12345 gibi.")
        }
    }

    private func add() {
        if isDone { return }
        do {
            let value = try amount.required()
            if save(value) {
                isDone = true
                dismiss()
            } else {
                // The alert over the tabs can't open while this sheet is up, so it is shown here.
                failure = model.takeSaveProblem()
            }
        } catch {
            problem = error
            asksForKeypad += 1
            AccessibilityNotification.Announcement(message(error)).post()
        }
    }
}

/// The amount and, under it, how it was read. It has the keypad at once.
private struct AddedAmount: View {
    @Binding var amount: NumberField
    let understood: String?
    let problem: String?
    let asksForKeypad: Int
    @ScaledMetric(relativeTo: .largeTitle) private var size: CGFloat = 48
    /// Here and not in the sheet, like in every form: from there the keypad didn't open on iOS 26.
    @FocusState private var isTyping: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Space.tight) {
            HStack(alignment: .firstTextBaseline, spacing: Space.small) {
                TextField(text: $amount.text, prompt: Text(verbatim: "0").quiet()) { Text("Tutar") }
                    .font(.system(size: size, weight: .bold))
                    .monospacedDigit()
                    .minimumScaleFactor(0.5)
                    .keyboardType(.decimalPad)
                    .focused($isTyping)
                    .task(id: asksForKeypad) { await takeTheKeypad() }
                    // With a prompt of its own, iOS 27 doesn't hand the label above to VoiceOver.
                    .accessibilityLabel(Text("Tutar"))
                    .accessibilityValue([amount.text, understood ?? ""].filter { !$0.isEmpty }.joined(separator: ", ").spoken)
                Text(verbatim: Currency.lira.rawValue)
                    .quiet()
                    .font(.title2.weight(.semibold))
                    // Not hidden: until there is a digit, nothing else says that the amount is in lira.
                    .accessibilityLabel(Text(verbatim: " \(Currency.lira.rawValue)".spoken))
            }
            // The line is always there, so nothing jumps with the first digit.
            Group {
                if let problem {
                    Label { Text(problem) } icon: { Image(systemName: "exclamationmark.circle") }
                        .foregroundStyle(Palette.kotu)
                } else {
                    Text(verbatim: understood ?? " ").quiet().accessibilityHidden(true)
                }
            }
            .font(.footnote)
        }
    }

    /// Asks again when the sheet has finished opening, in case the first wish was lost on the way.
    private func takeTheKeypad() async {
        isTyping = true
        try? await Task.sleep(for: .milliseconds(600))
        if !Task.isCancelled, !isTyping { isTyping = true }
    }
}
