import MoneyCore
import SwiftUI

/// A savings goal while its form is open.
struct GoalDraft: Equatable {
    /// Nothing to remove: a new further goal, or the main goal before it was set.
    let isNew: Bool
    let id: String
    var name: String
    var price: NumberField
    var saved: NumberField
    var monthly: NumberField

    var isMain: Bool { id == Goal.mainID }

    /// - Parameter goal: nil for a new further goal.
    init(_ goal: Goal?, input: NumberInput) {
        let start = goal ?? Goal()
        isNew = goal == nil || goal == Goal(id: Goal.mainID)
        id = start.id
        name = start.name
        price = NumberField(start.price, input: input)
        saved = NumberField(start.saved, input: input)
        monthly = NumberField(start.monthlySaving, input: input)
    }

    func change() throws(FieldProblem) -> (inout Ledger) -> Void {
        let name = try name.needed(.name), price = try price.needed(.price)
        let saved = try saved.orZero(.saved), monthly = try monthly.orZero(.monthly)
        let goal = Goal(id: id, name: name, price: price, monthlySaving: monthly, saved: saved)
        return { $0.put(goal) }
    }
}

/// "Hedef", the main one or a further one.
struct GoalForm: View {
    @State private var draft: GoalDraft
    private let start: GoalDraft

    init(_ draft: GoalDraft) {
        start = draft
        _draft = State(initialValue: draft)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextRow(name: "Hedefin adı", text: $draft.name, field: .name)
                    NumberRow(name: Text("Fiyatı (TL)"), number: $draft.price, field: .price, unit: .lira)
                    NumberRow(name: draft.isMain ? Text("Elindeki katkı (TL)") : Text("Biriken (TL)"),
                              number: $draft.saved, field: .saved, unit: .lira)
                    NumberRow(name: Text("Aylık birikim (TL)"), number: $draft.monthly, field: .monthly, unit: .lira)
                } footer: {
                    if draft.isMain {
                        Text("Katkı, örneğin satacağın aracın değeridir ve net varlığına eklenmez. Katkı ve aylık birikim isteğe bağlıdır.").quiet()
                    } else {
                        Text("Aylık birikim isteğe bağlıdır.").quiet()
                    }
                }
                if !draft.isNew {
                    DeleteRow(title: draft.isMain ? "Hedefi kaldır" : "Sil", question: DeleteQuestion(Goal(name: start.name))) { [id = draft.id] in $0.deleteGoal(id) }
                }
            }
            .formPage("Hedef", hasChanges: draft != start, startsAt: draft.isNew ? .name : nil,
                      fields: [.name, .price, .saved, .monthly], edit: draft.change)
        }
    }
}

/// "Varlık hedefi": the amount every asset is measured against.
struct AssetTargetForm: View {
    @State private var target: NumberField
    private let start: NumberField

    init(_ target: NumberField) {
        start = target
        _target = State(initialValue: target)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    NumberRow(name: Text("Hedef (TL)"), number: $target, field: .target, unit: .lira)
                } footer: {
                    Text("Her hisse, altın, fon ve döviz bu tutara göre ölçülür. Kapatmak için boş bırak.").quiet()
                }
            }
            .formPage("Varlık hedefi", hasChanges: target != start, startsAt: .target, edit: change)
        }
    }

    private func change() throws(FieldProblem) -> (inout Ledger) -> Void {
        let amount = try target.orZero(.target)
        return { $0.settings.assetTarget = amount }
    }
}
