import Foundation

/// One month's totals. Sales, transfers and carry-overs aren't in them (FR-TRX-002).
public struct MonthSummary: Identifiable, Hashable, Sendable {
    public let month: Month
    public internal(set) var income: Decimal = 0
    public internal(set) var spending: Decimal = 0
    public internal(set) var investment: Decimal = 0
    public internal(set) var hasRecords = false
    public var id: Int { month.index }
    /// Income minus spending. Investing isn't spending.
    public var left: Decimal { income - spending }
    /// (Income − spending) ÷ income. Nil without income (FR-TRX-003).
    public var savingsRate: Decimal? { income > 0 ? left.divided(by: income) : nil }
    public init(month: Month) { self.month = month }

    mutating func add(_ transaction: LedgerTransaction) {
        hasRecords = true
        switch transaction.kind {
        case .income: income += transaction.amount
        case .spending: spending += transaction.amount
        case .investment: investment += transaction.amount
        case .sale, .transfer, .carryOver: break
        }
    }
}

/// One year's totals and its averages over the months that have records (FR-TRX-004).
public struct YearSummary: Identifiable, Hashable, Sendable {
    public let year: Int
    public internal(set) var income: Decimal = 0
    public internal(set) var spending: Decimal = 0
    public internal(set) var investment: Decimal = 0
    public internal(set) var monthsWithRecords = 0
    public var id: Int { year }
    public var savingsRate: Decimal? { income > 0 ? (income - spending).divided(by: income) : nil }
    public var averageIncome: Decimal { average(income) }
    public var averageSpending: Decimal { average(spending) }
    public var averageInvestment: Decimal { average(investment) }
    private func average(_ total: Decimal) -> Decimal { monthsWithRecords > 0 ? total / Decimal(monthsWithRecords) : 0 }
}

/// What one category adds up to in a month.
public struct CategoryTotal: Identifiable, Hashable, Sendable {
    public let category: TransactionCategory
    public let total: Decimal
    /// By day, the earliest first.
    public let transactions: [LedgerTransaction]
    /// Compared with the month's largest category in the same list: 0 to 1, for a bar.
    public let shareOfLargest: Double
    public var id: String { category.id }
}

extension Ledger {
    /// Every month from the first record to today's month, or to the last record if that is later, with
    /// the empty ones in between.
    public func months(today: Day) -> [MonthSummary] {
        var first = Month(today), last = first
        for transaction in transactions {
            first = min(first, transaction.month)
            last = max(last, transaction.month)
        }
        // Every screen with totals goes through here with all records, so each finds its month by position.
        var months = (0...(last.index - first.index)).map { MonthSummary(month: first.adding($0)) }
        for transaction in transactions { months[transaction.month.index - first.index].add(transaction) }
        return months
    }

    /// One month alone, with zeros when it has no records. Adds up only that month's records.
    public func summary(of month: Month) -> MonthSummary {
        var summary = MonthSummary(month: month)
        for transaction in transactions where transaction.month == month { summary.add(transaction) }
        return summary
    }

    /// The months a list shows: without the empty ones after today and without empty years. A single record
    /// with a wrong year would otherwise put hundreds of empty months around this one.
    public func monthsToList(today: Day) -> [MonthSummary] {
        months(today: today).toList(today: today)
    }

    /// This month, with zeros when it has no records.
    public func thisMonth(today: Day) -> MonthSummary { summary(of: Month(today)) }
    /// Always twelve, ending with today's month.
    public func lastTwelveMonths(today: Day) -> [MonthSummary] { months(today: today).lastTwelve(today: today) }
    /// The last two years that have records, the earlier one first.
    public func years(today: Day) -> [YearSummary] { months(today: today).lastTwoYears }
}

/// The same questions for months that are already added up. A screen that asks more than one of them calls
/// `months(today:)` once, because that goes through all records.
extension [MonthSummary] {
    /// See `Ledger.monthsToList`.
    public func toList(today: Day) -> [MonthSummary] {
        let now = Month(today)
        let years = Set(filter(\.hasRecords).map(\.month.year)).union([now.year])
        return filter { $0.hasRecords || ($0.month <= now && years.contains($0.month.year)) }
    }

    /// See `Ledger.thisMonth`.
    public func thisMonth(today: Day) -> MonthSummary {
        first { $0.month == Month(today) } ?? MonthSummary(month: Month(today))
    }

    /// See `Ledger.lastTwelveMonths`.
    public func lastTwelve(today: Day) -> [MonthSummary] {
        let known = Dictionary(uniqueKeysWithValues: map { ($0.month, $0) })
        return (0..<12).map { Month(today).adding($0 - 11) }.map { known[$0] ?? MonthSummary(month: $0) }
    }

    /// See `Ledger.years`.
    public var lastTwoYears: [YearSummary] {
        var found: [Int: YearSummary] = [:]
        for month in self where month.hasRecords {
            var year = found[month.month.year] ?? YearSummary(year: month.month.year)
            year.income += month.income
            year.spending += month.spending
            year.investment += month.investment
            year.monthsWithRecords += 1
            found[month.month.year] = year
        }
        return [YearSummary](found.values.sorted { $0.year < $1.year }.suffix(2))
    }
}

extension Ledger {
    /// A month's categories for these kinds, the largest first, each with its records.
    public func categories(in month: Month, kinds: [TransactionKind]) -> [CategoryTotal] {
        let groups = Dictionary(grouping: transactions.filter { $0.month == month && kinds.contains($0.kind) }, by: \.category)
            .map { ($0.key, $0.value.sum(\.amount), $0.value.sorted { $0.day < $1.day }) }
            .sorted { ($0.1, $1.0.stored) > ($1.1, $0.0.stored) }
        let largest = max(groups.first?.1 ?? 1, 1)
        return groups.map { category, total, transactions in
            CategoryTotal(category: category, total: total, transactions: transactions,
                          shareOfLargest: min(1, max(0, (total / largest).drawable)))
        }
    }

    /// The categories used most, then the built-in ones; at most fifteen. For spending, "Diğer" is always
    /// among the first three (FR-TRX-005).
    public func suggestedCategories(for kind: TransactionKind) -> [TransactionCategory] {
        var uses: [TransactionCategory: Int] = [:]
        for transaction in transactions where transaction.kind == kind { uses[transaction.category, default: 0] += 1 }
        let used = uses.sorted { ($0.value, $1.key.stored) > ($1.value, $0.key.stored) }.map(\.key)
        let unused = kind.builtInCategories.map { TransactionCategory($0) }.filter { uses[$0] == nil }
        var list = Array((used + unused).filter { $0 != .other }.prefix(14))
        if kind == .spending { list.insert(.other, at: min(2, list.count)) }
        return list
    }

    /// The day a new record starts with: today in this month, otherwise the month's first day. In a month that starts
    /// after the latest day a new record may have, which only an old record can have put into the list, it is today
    /// (FR-CAL-003).
    public func newRecordDay(in month: Month, today: Day) -> Day {
        let first = month.day(1)
        return month == Month(today) || first > Day.latest(today: today, saved: nil) ? today : first
    }
}
