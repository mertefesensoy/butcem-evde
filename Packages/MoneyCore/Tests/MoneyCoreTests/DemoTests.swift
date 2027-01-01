import Foundation
import Testing
import MoneyCore

// Every test of the demo (`demo/ios/ButceYatirimTests/HesapTests.swift`), with the same numbers.
// Where a fix changes a result, the old one is named here and proven in `Packages/DemoDefects`.

let turkish = NumberFormat(language: .turkish)
let english = NumberFormat(language: .english)
/// A decimal without a detour through a floating point literal.
func n(_ text: String) -> Decimal { Decimal(exact: text)! }
func day(_ text: String) -> Day { Day(text)! }
let goldenDay = day("2026-12-29")

struct DemoTests {
    // testSayiOkuma. covers: FR-NUM-002
    @Test func readingNumbersOnACommaKeypad() {
        let input = NumberInput(separator: ",")
        #expect(input.read("1.234,56") == .success(n("1234.56")))
        #expect(input.read("12.5") == .success(n("12.5")))
        #expect(input.read("0.234") == .success(n("0.234")))
        #expect(input.read("0,000002") == .success(n("0.000002")))
        #expect(input.read("") == .failure(.empty))
        for text in ["abc", "1,2,3", "-5", "."] { #expect(input.read(text) == .failure(.notANumber), "\(text)") }
        // Changed: the demo reads this as 1500. It could also be one and a half.
        #expect(input.read("1.500") == .failure(.ambiguous(n("1.5"), 1500)))
    }

    // testBicim. covers: FR-NUM-005
    @Test func writingNumbers() {
        #expect(turkish.lira(n("1234567.4")) == "1.234.567 TL")
        #expect(turkish.percent(n("-0.124")) == "-%12,4")
        #expect(turkish.signed(n("-0.2")) == "0")
        #expect(turkish.price(n("0.0000019")) == "0,0000019")
        let input = NumberInput(separator: ",")
        for value in [n("1234.56"), n("0.000002"), 1_000_000] { #expect(input.read(input.text(for: value)) == .success(value)) }
    }

    // testTakvim. covers: FR-CAL-001
    @Test func calendar() {
        #expect(Month(day("2026-12-05")).adding(1).name(in: .turkish) == "Ocak 2027")
        #expect(Month(day("2027-01-31")).adding(1).day(31).text == "2027-02-28")
        #expect(Day("2027-02-29") == nil)
        #expect(Day(day("2028-02-29").date()).text == "2028-02-29")
    }

    // testTaksitler. covers: FR-DBT-001, FR-CAL-001
    @Test func instalments() {
        let debt = Debt(name: "T", count: 6, monthly: 1000, firstPayment: day("2026-10-31"))
        #expect(debt.status(today: day("2026-10-30")).paid == 0)
        #expect(debt.status(today: day("2026-11-30")).paid == 2)
        let status = debt.status(today: day("2026-12-31"))
        #expect(status.remainingAmount == 3000)
        #expect(status.nextPayment.map(Month.init)?.name(in: .turkish) == "Ocak 2027")
        #expect(Month(status.lastPayment).name(in: .turkish) == "Mart 2027")
        #expect(debt.status(today: day("2030-01-01")).remaining == 0)
    }

    // testOzet. covers: FR-TRX-002, FR-TRX-003, FR-TRX-004, FR-GOL-002
    @Test func monthsAndYears() {
        var ledger = Ledger()
        ledger.transactions = [
            LedgerTransaction(day: day("2026-10-01"), kind: .income, category: .init(.salary), amount: 100),
            LedgerTransaction(day: day("2026-12-01"), kind: .income, category: .init(.salary), amount: 200),
            LedgerTransaction(day: day("2026-12-02"), kind: .spending, category: .init(.rent), amount: 50),
            LedgerTransaction(day: day("2026-12-03"), kind: .sale, category: .init(stored: "S"), amount: 999),
        ]
        let months = ledger.months(today: goldenDay)
        #expect(months.map(\.hasRecords) == [true, false, true])
        #expect(months.last?.savingsRate == n("0.75"))
        #expect(ledger.lastTwelveMonths(today: goldenDay).count == 12)
        #expect(ledger.years(today: goldenDay).first?.monthsWithRecords == 2)

        let left = GoalProgress.example(price: 60_000)
        #expect(left.timeLeft(saving: 5000)?.text(in: .turkish) == "1 yıl")
        #expect(GoalProgress.example(price: 1).timeLeft(saving: 0) == nil)
    }

    // testWebIleAyniSonuc: the results the web version shows for the same sample data.
    // covers: FR-SUM-001, FR-SUM-003, FR-AST-001, FR-AST-005, FR-DBT-002, FR-GOL-001, FR-GOL-002
    @Test func goldenNumbers() throws {
        let ledger = Ledger.sample(today: goldenDay)
        #expect(ledger.netWorth(today: goldenDay).amount == 214_400)
        #expect(ledger.portfolio.value == 188_200)
        #expect(ledger.portfolio.totalReturn == 25_100)
        #expect(ledger.remainingDebt(today: goldenDay) == 70_100)
        let goal = ledger.goalProgress
        #expect(goal.remaining == 504_700)
        #expect(goal.timeLeft(saving: 12_000)?.text(in: .turkish) == "3 yıl 7 ay")
        let december = try #require(ledger.months(today: goldenDay).last)
        #expect(december.income == 84_500)
        #expect(december.spending == 53_560)
        #expect(ledger.debtOverview(today: goldenDay).cardPlan.map(\.amount) == [4250, 4250, 4250, 4250, 2400])
    }

    /// The demo's own data, in which the current account is an asset: what it gave before there was money in hand.
    // covers: FR-SUM-003, FR-CSH-003
    @Test func goldenNumbersOfTheDemosOwnData() throws {
        let ledger = try Ledger.beforeCash(), goal = ledger.goalProgress
        #expect(ledger.netWorth(today: goldenDay).amount == 214_400)
        #expect(ledger.portfolio.value == 188_200)
        #expect(ledger.portfolio.totalReturn == 25_100)
        #expect(ledger.remainingDebt(today: goldenDay) == 70_100)
        #expect(goal.remaining == 504_700)
        #expect(goal.timeLeft(saving: 12_000)?.text(in: .turkish) == "3 yıl 7 ay")
        let december = try #require(ledger.months(today: goldenDay).last)
        #expect(december.income == 84_500)
        #expect(december.spending == 53_560)
        #expect(ledger.debtOverview(today: goldenDay).cardPlan.map(\.amount) == [4250, 4250, 4250, 4250, 2400])
    }

    // testKategoriOnerileri. covers: FR-TRX-005
    @Test func categorySuggestions() {
        #expect(Ledger().suggestedCategories(for: .spending).prefix(3).map(\.stored) == ["Market", "Kira", "Diğer"])
        var ledger = Ledger()
        ledger.transactions = [LedgerTransaction(day: goldenDay, category: .other, amount: 1),
                               LedgerTransaction(day: goldenDay, category: .init(.rent), amount: 1)]
        let list = ledger.suggestedCategories(for: .spending)
        #expect(list.first?.builtIn == .rent)
        #expect(list.count { $0 == .other } == 1)
        #expect(!ledger.suggestedCategories(for: .income).contains(TransactionCategory(.rent)))
    }

    // testAlim. covers: FR-AST-004
    @Test func purchase() {
        var edit = AssetEdit()
        edit.quantity = 100
        edit.averageCost = n("10.5")
        let asset = Asset(edit, today: goldenDay).adding(Lot(day: goldenDay, quantity: 100, unitPrice: n("14.5")))
        #expect(asset.averageCost == n("12.5"))
        #expect(asset.quantity == 200)
    }
}

extension GoalProgress {
    static func example(price: Decimal, saved: Decimal = 0, monthly: Decimal = 0) -> GoalProgress {
        var ledger = Ledger()
        ledger.goal = Goal(name: "G", price: price, monthlySaving: monthly, saved: saved)
        return ledger.goalProgress
    }
}
