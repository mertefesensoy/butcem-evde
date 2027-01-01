import Foundation

/// "Eldeki para": the money that isn't in an asset (ADR-0019).
///
/// It is never stored. Only the opening amount is (`LedgerSettings.openingCash`), and the rest is added up from
/// the records each time, so it stays right when a record is edited, deleted or brought back.
extension Ledger {
    /// The opening amount, plus income and sales, less spending and investments, for the records up to `today`.
    /// Transfers and carry-overs don't change it. It may be below zero. Nil while nobody has said how it starts.
    public func cashInHand(today: Day) -> Decimal? { settings.openingCash.map { $0 + recordedCash(through: today) } }

    /// What the records alone give.
    public func recordedCash(through day: Day) -> Decimal {
        transactions.reduce(0) { $1.day <= day ? $0 + $1.cashChange : $0 }
    }

    /// "Şu an elinde ne kadar var?": moves the opening amount so that money in hand is the answer today.
    public mutating func setCashInHand(_ amount: Decimal, today: Day) {
        settings.openingCash = amount - recordedCash(through: today)
    }

    /// The other answer: nothing was there before the first record. So what is put aside for the goal came out of the
    /// records too, and counting it here again would double it.
    public mutating func countCashFromRecords() { settings.openingCash = -goalCash }

    /// What `countCashFromRecords()` leads to, for showing it before.
    public func cashFromRecords(today: Day) -> Decimal { recordedCash(through: today) - goalCash }

    /// What the records after `day` will change, one amount for each day, the earliest first. Days on which
    /// nothing changes are left out.
    func cashChanges(after day: Day, through last: Day) -> [CashChange] {
        var changes: [Day: Decimal] = [:]
        for record in transactions where record.day > day && record.day <= last { changes[record.day, default: 0] += record.cashChange }
        return changes.filter { $0.value != 0 }.map { CashChange(day: $0.key, amount: $0.value) }.sorted { $0.day < $1.day }
    }
}

/// What one day does to money in hand, without saying which records did it.
struct CashChange: Hashable, Sendable {
    let day: Day
    let amount: Decimal
}

extension LedgerTransaction {
    var cashChange: Decimal {
        switch kind {
        case .income, .sale: amount
        case .spending, .investment: -amount
        case .transfer, .carryOver: 0
        }
    }
}
