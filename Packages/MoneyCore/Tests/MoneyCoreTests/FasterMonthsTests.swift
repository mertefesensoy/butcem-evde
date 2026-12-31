import Foundation
import Testing
@testable import MoneyCore

// Months are added up by position since 31 December 2026 (docs/implementations/2026-12-31-speed.md).

@Suite("The faster totals are the same totals (FR-TRX-002)")
struct FasterMonthsTests {
    /// As it was before: a dictionary by month.
    private static func formerMonths(_ ledger: Ledger, today: Day) -> [MonthSummary] {
        var found: [Month: MonthSummary] = [:]
        for transaction in ledger.transactions {
            var summary = found[transaction.month] ?? MonthSummary(month: transaction.month)
            summary.hasRecords = true
            switch transaction.kind {
            case .income: summary.income += transaction.amount
            case .spending: summary.spending += transaction.amount
            case .investment: summary.investment += transaction.amount
            case .sale, .transfer, .carryOver: break
            }
            found[transaction.month] = summary
        }
        let now = Month(today)
        let first = min(found.keys.min() ?? now, now), last = max(found.keys.max() ?? now, now)
        return (0...(last.index - first.index)).map { first.adding($0) }.map { found[$0] ?? MonthSummary(month: $0) }
    }

    @Test func madeUpLedgersGiveTheSameMonths() {
        var dice = Dice(62)
        for _ in 0..<400 {
            let ledger = Ledger.random(&dice, today: goldenDay)
            for today in [goldenDay, day("2024-02-29"), day("2031-01-01")] {
                let former = FasterMonthsTests.formerMonths(ledger, today: today)
                #expect(ledger.months(today: today) == former)
                for month in former { #expect(ledger.summary(of: month.month) == month) }
                #expect(ledger.thisMonth(today: today) == former.thisMonth(today: today))
            }
        }
    }

    @Test func noRecordsAndRecordsFarAwayGiveTheSameMonths() {
        var ledger = Ledger()
        #expect(ledger.months(today: goldenDay) == [MonthSummary(month: Month(goldenDay))])
        for text in ["2026-12-31", "2027-01-01", "0001-01-01", "9999-12-31"] {
            ledger.put(LedgerTransaction(day: day(text), kind: .income, amount: n("0.01")))
            #expect(ledger.months(today: goldenDay) == FasterMonthsTests.formerMonths(ledger, today: goldenDay))
        }
    }
}
