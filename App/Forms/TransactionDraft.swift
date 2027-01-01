import Foundation
import MoneyCore

/// A record while its form is open (FR-TRX-001).
struct TransactionDraft: Equatable {
    /// The four choices at the top. "Diğer" holds the kinds that stay out of the totals.
    enum Group: CaseIterable, Identifiable {
        case spending, income, investment, others
        var id: Self { self }
        var label: String {
            switch self {
            case .spending: TransactionKind.spending.label
            case .income: TransactionKind.income.label
            case .investment: TransactionKind.investment.label
            case .others: BuiltInCategory.other.label
            }
        }
    }

    let isNew: Bool
    let id: String
    var amount: NumberField
    var day: Day
    /// The day an existing record has in the ledger. Nil for a new one.
    private let savedDay: Day?
    var note: String
    /// Change it freely: every kind remembers its own category while the form is open.
    var kind: TransactionKind { didSet { if group == .others { lastOther = kind } } }
    private var lastOther = TransactionKind.transfer
    private var choices: [TransactionKind: TransactionCategory] = [:]
    /// Chosen from the full list, or the record's own: shown as the first chip.
    private var first: [TransactionKind: TransactionCategory] = [:]

    init(new kind: TransactionKind, day: Day, input: NumberInput) {
        isNew = true
        id = Ledger.newID()
        amount = NumberField(input: input)
        self.day = day
        savedDay = nil
        note = ""
        self.kind = kind
        if group == .others { lastOther = kind }
    }

    init(_ record: LedgerTransaction, input: NumberInput) {
        isNew = false
        id = record.id
        amount = NumberField(record.amount, input: input)
        day = record.day
        savedDay = record.day
        note = record.note
        kind = record.kind
        if group == .others { lastOther = kind }
        chooseFromList(record.category)
    }

    var group: Group {
        get {
            switch kind {
            case .spending: .spending
            case .income: .income
            case .investment: .investment
            case .sale, .transfer, .carryOver: .others
            }
        }
        set {
            switch newValue {
            case .spending: kind = .spending
            case .income: kind = .income
            case .investment: kind = .investment
            case .others: kind = lastOther
            }
        }
    }

    // MARK: Category

    /// Nil until one is chosen. A kind with a single built-in category has it chosen already.
    var category: TransactionCategory? {
        if let chosen = choices[kind] { return chosen }
        let builtIn = kind.builtInCategories
        return builtIn.count == 1 ? TransactionCategory(builtIn[0]) : nil
    }

    mutating func choose(_ category: TransactionCategory) { choices[kind] = category }

    mutating func chooseFromList(_ category: TransactionCategory) {
        choices[kind] = category
        first[kind] = category
    }

    /// The chips: the first six that MoneyCore suggests, after the one that was chosen from the full list.
    func offered(in ledger: Ledger) -> [TransactionCategory] {
        var list = ledger.suggestedCategories(for: kind)
        if let first = first[kind] {
            list.removeAll { $0 == first }
            list.insert(first, at: 0)
        }
        return Array(list.prefix(6))
    }

    /// The words a person typed for this kind, for the full list. In alphabetical order.
    func ownCategories(in ledger: Ledger) -> [TransactionCategory] {
        let builtIn = kind.builtInCategories.map { TransactionCategory($0) }
        let used = Set(ledger.transactions.lazy.filter { $0.kind == kind }.map(\.category)).union([category].compactMap { $0 })
        return used.subtracting(builtIn).sorted { $0.label.localizedStandardCompare($1.label) == .orderedAscending }
    }

    // MARK: Saving

    /// Where its calendar ends, and the latest day "Kaydet" takes (FR-CAL-003).
    func latestDay(today: Day) -> Day { .latest(today: today, saved: savedDay) }

    /// Whether closing the form would lose something. Another kind alone is nothing yet in a new record.
    func differs(from start: TransactionDraft) -> Bool {
        amount != start.amount || day != start.day || note != start.note || choices[kind] != start.choices[kind]
            || (!isNew && kind != start.kind)
    }

    /// The record, or the first field that is wrong.
    func record(today: Day) throws(FieldProblem) -> LedgerTransaction {
        let amount = try amount.needed(.amount)
        guard let category else { throw FieldProblem(.category, .noCategory) }
        let day = try day.notAfter(latestDay(today: today))
        return LedgerTransaction(id: id, day: day, kind: kind, category: category, note: note.withoutEdges, amount: amount)
    }

    func change(today: Day) throws(FieldProblem) -> (inout Ledger) -> Void {
        let record = try record(today: today)
        return { $0.put(record) }
    }
}
