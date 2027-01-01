import MoneyCore
import SwiftUI

/// "Para ekle": an amount alone (FR-GOL-003), for the main goal or a further one.
struct AddMoneySheet: View {
    let goal: Goal
    /// Saves the amount and returns whether that worked.
    let save: @MainActor (Decimal) -> Bool

    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize
    /// Room for the bar, the amount and three lines of explanation. What doesn't fit scrolls.
    @ScaledMetric(relativeTo: .body) private var height: CGFloat = 300
    @State private var amount = NumberField(input: .keypad)

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    AmountField(amount: $amount)
                } header: {
                    if goal.id != Goal.mainID { Text(goal.name).quiet().textCase(nil) }
                } footer: {
                    if let explanation { explanation.quiet() }
                }
            }
            .formPage("Para ekle", button: "Ekle", hasChanges: !amount.isEmpty, startsAt: .amount) { _ throws(FieldProblem) in
                save(try amount.needed(.amount))
            }
        }
        // Hedef's own buttons are teal. In its sheet they look like those of every other form.
        .tint(nil)
        .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.height(height)])
        // A sheet that isn't full height is glass on iOS 26, and the lake under it made the grey text unreadable.
        .presentationBackground(Color(.systemGroupedBackground))
    }

    /// Where the money comes from (FR-GOL-003).
    private var explanation: Text? {
        if model.ledger.cashInHand(today: model.today) == nil {
            goal.id == Goal.mainID ? Text("Hedef hesabına nakit olarak eklenir. Başka bir hesabından aldıysan oradaki tutarı da düşür.") : nil
        } else if goal.id == Goal.mainID {
            Text("Eldeki parandan hedef hesabına geçer. Net varlığın değişmez.")
        } else {
            Text("Bu hedef net varlığına katılmaz, eldeki paran da değişmez.")
        }
    }
}
