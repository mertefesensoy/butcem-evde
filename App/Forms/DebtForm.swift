import MoneyCore
import SwiftUI

/// A debt while its form is open.
struct DebtDraft: Equatable {
    /// Nil for a new one.
    let original: String?
    private let id: String
    var kind: DebtKind
    var name: String
    var monthly: NumberField
    var count: NumberField
    var firstPayment: Day
    /// The first payment an existing plan has in the ledger. Nil for a new one.
    private let savedFirstPayment: Day?

    init(newOn today: Day, input: NumberInput) {
        original = nil
        id = Ledger.newID()
        kind = .card
        name = ""
        monthly = NumberField(input: input)
        count = monthly
        firstPayment = today
        savedFirstPayment = nil
    }

    init(_ debt: Debt, input: NumberInput) {
        original = debt.id
        id = debt.id
        kind = debt.kind
        name = debt.name
        monthly = NumberField(debt.monthly, input: input)
        count = NumberField(Decimal(debt.count), input: input)
        firstPayment = debt.firstPayment
        savedFirstPayment = debt.firstPayment
    }

    /// Where its calendar ends, and the latest first payment "Kaydet" takes (FR-CAL-003). The instalments after it
    /// follow from it, however far ahead they are.
    func latestFirstPayment(today: Day) -> Day { .latest(today: today, saved: savedFirstPayment) }

    /// What was typed, or the first field that is wrong.
    func debt(today: Day) throws(FieldProblem) -> Debt {
        let name = try name.needed(.name), monthly = try monthly.needed(.monthly), count = try instalments()
        let firstPayment = try firstPayment.notAfter(latestFirstPayment(today: today))
        return Debt(id: id, name: name, kind: kind, count: count, monthly: monthly, firstPayment: firstPayment)
    }

    private func instalments() throws(FieldProblem) -> Int {
        if count.isEmpty { throw FieldProblem(.count, .number(.empty)) }
        guard let count = count.readable, let whole = Int(count.exactText), Debt.countRange.contains(whole) else {
            throw FieldProblem(.count, .notACount)
        }
        return whole
    }

    /// How far the plan is, as soon as the instalment and the count can be read. It needs no name.
    func status(today: Day) -> DebtStatus? {
        guard let monthly = monthly.readable, monthly > 0, let count = try? instalments() else { return nil }
        return Debt(id: id, name: name, kind: kind, count: count, monthly: monthly, firstPayment: firstPayment).status(today: today)
    }

    func change(today: Day) throws(FieldProblem) -> (inout Ledger) -> Void {
        let debt = try debt(today: today)
        return { $0.put(debt) }
    }
}

/// "Yeni borç" and "Borç".
struct DebtForm: View {
    @State private var draft: DebtDraft
    private let start: DebtDraft
    @Environment(AppModel.self) private var model

    init(_ draft: DebtDraft) {
        start = draft
        _draft = State(initialValue: draft)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ChoiceRow(name: "Tür", selection: $draft.kind) {
                        ForEach(DebtKind.allCases) { Text(verbatim: $0.label).tag($0) }
                    }
                    TextRow(name: "Ad", text: $draft.name, field: .name)
                    NumberRow(name: Text("Aylık taksit (TL)"), number: $draft.monthly, field: .monthly, unit: .lira)
                    NumberRow(name: Text("Toplam taksit sayısı"), number: $draft.count, field: .count, keyboard: .numberPad)
                    DayRow(name: "İlk ödeme tarihi", day: $draft.firstPayment, latest: draft.latestFirstPayment(today: model.today))
                    if let status = draft.status(today: model.today) {
                        let left = NumberFormat(language: model.language).lira(status.remainingAmount)
                        AmountRow(Text("\(status.paid) / \(status.debt.count) ödendi"), String(localized: "Kalan \(left)"))
                    }
                } footer: {
                    Text("Tarihi gelen taksitler ödenmiş sayılır.").quiet()
                }
                if let id = draft.original, let debt = model.ledger.debts.first(where: { $0.id == id }) {
                    DeleteRow(question: DeleteQuestion(debt)) { $0.deleteDebt(id) }
                }
            }
            .formPage(draft.original == nil ? "Yeni borç" : "Borç", hasChanges: draft != start,
                      startsAt: draft.original == nil ? .name : nil,
                      fields: [.name, .monthly, .count],
                      edit: { () throws(FieldProblem) in try draft.change(today: model.today) })
        }
    }
}
