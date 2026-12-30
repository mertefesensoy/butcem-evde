import Foundation

/// A debt on a given day.
public struct DebtStatus: Identifiable, Hashable, Sendable {
    public let debt: Debt
    /// Instalments due today or earlier (FR-DBT-001).
    public let paid: Int
    public var id: String { debt.id }
    public var remaining: Int { debt.count - paid }
    public var remainingAmount: Decimal { Decimal(remaining) * debt.monthly }
    public var isFinished: Bool { remaining == 0 }
    /// Nil when nothing is left.
    public var nextPayment: Day? { isFinished ? nil : debt.paymentDay(paid) }
    public var lastPayment: Day { debt.paymentDay(debt.count - 1) }
    /// The bowl: paid ÷ count, full when it is done (FR-LAK-003).
    public var level: WaterLevel { WaterLevel(Decimal(paid), of: Decimal(debt.count)) }
}

public struct MonthAmount: Identifiable, Hashable, Sendable {
    public let month: Month
    public let amount: Decimal
    /// Compared with the largest month of the same plan: 0 to 1, for a bar.
    public let shareOfLargest: Double
    public var id: Int { month.index }
}

/// One instalment that is still to come.
public struct Payment: Hashable, Sendable {
    public let debtID: String
    public let name: String
    public let day: Day
    public let amount: Decimal
    /// The third of nine: 3 and 9.
    public let number: Int, count: Int
}

extension Sequence<Payment> {
    /// What several instalments add up to.
    public var total: Decimal { sum(\.amount) }
}

/// Everything the Borç screen shows.
public struct DebtOverview: Hashable, Sendable {
    /// All that is left to pay, in lira.
    public let total: Decimal
    /// Unfinished, the largest first.
    public let cards: [DebtStatus], others: [DebtStatus]
    public let finished: [DebtStatus]
    public let cardTotal: Decimal
    /// What will reach the cards month by month (FR-DBT-002).
    public let cardPlan: [MonthAmount]
    public var isEmpty: Bool { cards.isEmpty && others.isEmpty && finished.isEmpty }
}

extension Debt {
    /// The day of an instalment, counted from 0. The 31st falls back to a short month's last day.
    public func paymentDay(_ index: Int) -> Day { Month(firstPayment).adding(index).day(firstPayment.day) }

    public func status(today: Day) -> DebtStatus {
        DebtStatus(debt: self, paid: (0..<count).prefix { paymentDay($0) <= today }.count)
    }
}

extension Ledger {
    /// The largest remaining amount first.
    public func debtStatuses(today: Day) -> [DebtStatus] {
        debts.map { $0.status(today: today) }.sorted { $0.remainingAmount > $1.remainingAmount }
    }

    public func remainingDebt(today: Day) -> Decimal { debtStatuses(today: today).sum(\.remainingAmount) }

    public func debtOverview(today: Day) -> DebtOverview {
        let all = debtStatuses(today: today), open = all.filter { !$0.isFinished }
        let cards = open.filter { $0.debt.kind == .card }
        var plan: [Month: Decimal] = [:]
        for status in cards {
            for i in status.paid..<status.debt.count { plan[Month(status.debt.paymentDay(i)), default: 0] += status.debt.monthly }
        }
        let largest = max(plan.values.max() ?? 1, 1)
        return DebtOverview(
            total: all.sum(\.remainingAmount),
            cards: cards,
            others: open.filter { $0.debt.kind != .card },
            finished: all.filter(\.isFinished),
            cardTotal: cards.sum(\.remainingAmount),
            cardPlan: plan.sorted { $0.key < $1.key }.map {
                MonthAmount(month: $0.key, amount: $0.value, shareOfLargest: min(1, max(0, ($0.value / largest).drawable)))
            })
    }

    /// Instalments after today, up to and including `last`, the earliest first.
    public func payments(after today: Day, through last: Day) -> [Payment] {
        var found: [Payment] = []
        for debt in debts {
            for i in debt.status(today: today).paid..<debt.count {
                let day = debt.paymentDay(i)
                if day > last { break }
                found.append(Payment(debtID: debt.id, name: debt.name, day: day, amount: debt.monthly, number: i + 1, count: debt.count))
            }
        }
        return found.sorted { ($0.day, $0.name) < ($1.day, $1.name) }
    }
}
