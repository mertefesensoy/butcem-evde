import Foundation
import Testing
import MoneyCore

struct LedgerTests {
    let sample = Ledger.sample(today: goldenDay)

    // covers: FR-SUM-001, FR-SUM-002, FR-LAK-002, FR-CSH-001
    @Test func whatNetWorthIsMadeOf() {
        let net = sample.netWorth(today: goldenDay)
        #expect(net.assets == 269_500 && net.cash == 15_000 && net.debt == 70_100)
        #expect(net.owned == 284_500 && net.owed == 70_100 && net.amount == 214_400)
        #expect(net.parts.map(\.kind) == [.stock, .gold, .fund, .crypto])
        #expect(net.goalAccount == 45_300)
        #expect(net.parts.map(\.value).reduce(0, +) + 45_300 + 15_000 == net.owned)
        guard case .water(let level) = net.lake else { Issue.record("no water"); return }
        #expect(turkish.percent(level.ratio) == "%75,4")
    }

    /// The same with the current account as an asset, as the demo has it.
    // covers: FR-SUM-001, FR-SUM-002, FR-LAK-002
    @Test func whatTheDemosNetWorthIsMadeOf() throws {
        let net = try Ledger.beforeCash().netWorth(today: goldenDay)
        #expect(net.owned == 284_500)
        #expect(net.owed == 70_100)
        #expect(net.parts.map(\.kind) == [.stock, .gold, .fund, .crypto, .cash])
        #expect(net.parts.map(\.value) == [97_200, 47_200, 43_800, 36_000, 15_000])
        #expect(net.goalAccount == 45_300)
        guard case .water(let level) = net.lake else { Issue.record("no water"); return }
        #expect(turkish.percent(level.ratio) == "%75,4")
        #expect(!level.isFull)
    }

    // covers: FR-LAK-002
    @Test func theSummaryLakeCanBeEmpty() {
        #expect(Ledger().netWorth(today: goldenDay).lake == .nothingYet)
        var ledger = sample
        ledger.assets = []
        #expect(ledger.netWorth(today: goldenDay).lake == .debtIsLarger)
        ledger = sample
        ledger.debts = []
        #expect(ledger.netWorth(today: goldenDay).lake == .water(WaterLevel(ratio: 1)))
    }

    // covers: FR-LAK-001, FR-LAK-003, FR-GOL-001
    @Test func theGoalLakeStandsAtTheRealShare() {
        let goal = sample.goalProgress
        #expect(turkish.progress(goal.level) == "%43,9")
        #expect(abs(goal.level.fraction - 0.4392) < 0.0001)
        #expect(goal.saved == 395_300)
        #expect(goal.reachedMonth(today: goldenDay)?.whenText(in: .turkish) == "2030 Temmuz'da")
        // What the person already has isn't part of net worth.
        var without = sample
        without.goal.saved = 0
        #expect(without.netWorth(today: goldenDay) == sample.netWorth(today: goldenDay))
    }

    // covers: FR-LAK-003
    @Test func aHairBelowTheGoalIsNotFull() {
        // So close that the nearest Double is 1, and the lake would be drawn full.
        let level = WaterLevel(n("999999999999999.99"), of: n("1000000000000000"))
        #expect(level.ratio.drawable == 1)
        #expect(!level.isFull && level.fraction < 1)
        #expect(WaterLevel(ratio: 1).fraction == 1 && WaterLevel(ratio: 2).fraction == 1 && WaterLevel(ratio: -1).fraction == 0)
    }

    // covers: FR-LAK-001, FR-LAK-003
    @Test func fullMeansDoneAndNothingElse() {
        let almost = GoalProgress.example(price: 1_000_000, saved: n("999999.99"))
        #expect(!almost.level.isFull && almost.level.fraction < 1 && !almost.isReached)
        #expect(turkish.progress(almost.level) == "%99,9")
        let done = GoalProgress.example(price: 1_000_000, saved: 1_200_000)
        #expect(done.level.isFull && done.level.fraction == 1 && done.isReached)
        #expect(done.remaining == 0)
        let none = GoalProgress.example(price: 0, saved: 100)
        #expect(!none.isSet && !none.isReached && none.level.fraction == 0 && none.timeLeft(saving: 10) == nil)
    }

    // covers: FR-LAK-003
    @Test func instalmentBowls() {
        let statuses = sample.debtStatuses(today: goldenDay)
        #expect(statuses.map { "\($0.paid)/\($0.debt.count)" } == ["11/24", "4/9", "2/6"])
        #expect(statuses[1].level.ratio == Decimal(4) / 9)
        #expect(sample.debts[0].status(today: day("2030-01-01")).level.isFull)
    }

    // covers: FR-LAK-003, FR-TRX-003
    @Test func theSavingsBowl() {
        func bowl(income: Decimal, spending: Decimal) -> SavingsBowl {
            var ledger = Ledger()
            ledger.transactions = [LedgerTransaction(day: goldenDay, kind: .income, amount: income),
                                   LedgerTransaction(day: goldenDay, kind: .spending, amount: spending),
                                   LedgerTransaction(day: goldenDay, kind: .investment, amount: 1000)]
            return ledger.thisMonth(today: goldenDay).savingsBowl
        }
        #expect(bowl(income: 200, spending: 50) == .water(WaterLevel(ratio: n("0.75"))))
        #expect(bowl(income: 0, spending: 50) == .noIncome)
        #expect(bowl(income: 100, spending: 150) == .overspent(rate: n("-0.5")))
        #expect(bowl(income: 100, spending: 100) == .water(WaterLevel(ratio: 0)))
    }

    // covers: FR-DBT-002
    @Test func theBorcScreensFigures() {
        let debts = sample.debtOverview(today: goldenDay)
        #expect(debts.total == 70_100)
        #expect(debts.cardTotal == 19_400)
        #expect(debts.cards.map(\.debt.name) == ["Telefon taksiti", "Beyaz eşya"])
        #expect(debts.others.map(\.debt.name) == ["İhtiyaç kredisi"])
        #expect(debts.finished.isEmpty)
        #expect(debts.cardPlan.first?.month == Month(year: 2027, month: 1))
        #expect(debts.cardPlan.last.map { ($0.shareOfLargest * 1000).rounded() } == 565)
        #expect(sample.debtOverview(today: day("2030-01-01")).finished.count == 3)
    }

    // covers: FR-DBT-001
    @Test func paymentsStillToCome() {
        let next = sample.payments(after: goldenDay, through: day("2027-02-10"))
        #expect(next.map(\.day.text) == ["2027-01-10", "2027-01-10", "2027-01-10", "2027-02-10", "2027-02-10", "2027-02-10"])
        #expect(next.first?.name == "Beyaz eşya")
        #expect(next.first?.number == 3)
        #expect(sample.payments(after: day("2027-01-10"), through: day("2027-01-31")).isEmpty, "due today counts as paid")
    }

    // covers: FR-SUM-002
    @Test func theLastTwelveMonthsHaveNoGaps() throws {
        var ledger = Ledger()
        for (text, amount) in [("2025-03-31", 9), ("2025-04-01", 100), ("2026-03-02", 40)] as [(String, Decimal)] {
            ledger.transactions.append(LedgerTransaction(day: day(text), kind: .spending, amount: amount))
        }
        let months = ledger.lastTwelveMonths(today: day("2026-03-15"))
        #expect(months.map(\.month) == (0..<12).map { Month(day("2025-04-10")).adding($0) })
        #expect(months.map(\.spending) == [100, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 40], "months without records are there, with zeros")
        #expect(ledger.thisMonth(today: day("2026-03-15")).spending == 40)
        #expect(ledger.thisMonth(today: day("2026-02-15")).spending == 0)
    }

    // covers: FR-TRX-002, FR-TRX-004
    @Test func yearlyAveragesUseOnlyMonthsWithRecords() throws {
        var ledger = Ledger()
        for (text, amount) in [("2024-05-01", 1), ("2025-03-01", 100), ("2025-07-01", 300), ("2026-01-01", 50)] as [(String, Decimal)] {
            ledger.transactions.append(LedgerTransaction(day: day(text), kind: .spending, amount: amount))
        }
        let years = ledger.years(today: goldenDay)
        #expect(years.map(\.year) == [2025, 2026])
        #expect(years[0].averageSpending == 200)
        #expect(years[0].savingsRate == nil)
    }

    // covers: FR-TRX-001
    @Test func aMonthsCategories() {
        let month = Month(goldenDay)
        let list = sample.categories(in: month, kinds: [.spending])
        #expect(list.map(\.category.stored) == ["Kira", "Kredi kartı ödemesi", "Market", "Ulaşım ve araç", "Elektrik"])
        #expect(list[0].shareOfLargest == 1)
        #expect(list.map(\.total).reduce(0, +) == 53_560)
        #expect(sample.newRecordDay(in: month, today: goldenDay) == goldenDay)
        #expect(sample.newRecordDay(in: month.adding(-1), today: goldenDay).text == "2026-11-01")
    }

    // An old record of 2062 has a page in Aylar, and a new record could start there.
    // covers: FR-CAL-003
    @Test func aNewRecordNeverStartsBeyondTheLimit() {
        func start(_ month: Int, _ year: Int) -> String {
            Ledger().newRecordDay(in: Month(year: year, month: month), today: goldenDay).text
        }
        #expect(start(11, 2027) == "2027-11-01")
        #expect(start(12, 2027) == "2027-12-01", "the month in which the year ends")
        #expect(start(1, 2028) == "2026-12-29", "the first month after it")
        #expect(start(12, 2062) == "2026-12-29")
    }

    @Test func typingABuiltInLabelPicksTheBuiltInCategory() {
        let labels: (BuiltInCategory) -> String = { $0 == .rent ? "Rent" : $0.rawValue }
        #expect(TransactionCategory(typed: " rent ", for: .spending, label: labels).builtIn == .rent)
        #expect(TransactionCategory(typed: "Rent", for: .income, label: labels).stored == "Rent")
        #expect(TransactionCategory(typed: "Kahve", for: .spending, label: labels).builtIn == nil)
        #expect(TransactionCategory(stored: "").builtIn == .other)
    }

    // covers: FR-GOL-003, FR-CSH-001
    @Test func addingToTheGoalNeedsOnlyAnAmount() {
        var ledger = sample
        ledger.addToGoal(amount: 1_500, today: goldenDay)
        ledger.addToGoal(amount: n("0.5"), today: goldenDay)
        #expect(ledger.assets.count == sample.assets.count + 1)
        #expect(ledger.assets.last?.name == "Birikim")
        #expect(ledger.assets.last?.quantity == n("1500.5"))
        #expect(ledger.goalProgress.saved == sample.goalProgress.saved + n("1500.5"))
        #expect(ledger.netWorth(today: goldenDay).amount == 214_400, "it only moved")
        #expect(ledger.cashInHand(today: goldenDay) == 15_000 - n("1500.5"))
        ledger.addToGoal(amount: 0, today: goldenDay)
        #expect(ledger.goalProgress.saved == sample.goalProgress.saved + n("1500.5"))
        ledger.addToGoal("sample-goal-1", amount: 100, today: goldenDay)
        #expect(ledger.extraGoalProgress[0].saved == 21_100)
        #expect(ledger.extraGoalProgress[0].account == 0)
    }

    // covers: FR-GOL-002
    @Test func theSliderForAMonthlySaving() {
        let trial = sample.goalProgress.trial
        #expect(trial.start == 12_000)
        #expect(trial.range == 100...30_000)
        #expect(GoalProgress.example(price: 360_000).trial.start == 10_000)
        #expect(GoalProgress.example(price: 10).trial.start == 100)
        #expect(SavingTrial.amount(at: 12_349) == 12_300)
        #expect(SavingTrial.amount(at: 3) == 100)
        #expect(SavingTrial.amount(at: .nan) == 100)
    }

    // covers: FR-STO-004
    @Test func aDeletedRecordComesBackInItsPlace() {
        var ledger = sample
        let deletions = [
            ledger.deleteTransaction(sample.transactions[3].id), ledger.deleteAsset(sample.assets[0].id),
            ledger.deleteDebt(sample.debts[2].id), ledger.deleteGoal(sample.extraGoals[0].id),
        ].compactMap { $0 }
        #expect(deletions.count == 4)
        #expect(ledger.recordCount == sample.recordCount - 3)
        #expect(ledger.extraGoals.isEmpty)
        for deletion in deletions { ledger.undo(deletion) }
        #expect(ledger == sample)
        let nothing = ledger.deleteAsset("nobody")
        #expect(nothing == nil)
        #expect(ledger == sample)
    }

    // The main goal can't disappear, so deleting it empties it.
    // covers: FR-STO-004
    @Test func theMainGoalComesBackToo() throws {
        var ledger = sample
        let deleted = ledger.deleteGoal(Goal.mainID)
        #expect(!ledger.goalProgress.isSet && ledger.goal.id == Goal.mainID)
        #expect(ledger.assets == sample.assets && ledger.extraGoals == sample.extraGoals)
        let again = ledger.deleteGoal(Goal.mainID)
        #expect(again == nil, "there was nothing left to delete")
        ledger.undo(try #require(deleted))
        #expect(ledger == sample)
    }

    // covers: FR-STO-004
    @Test func undoNeverDoublesOrCrashes() throws {
        var ledger = sample
        let last = try #require(sample.transactions.last)
        let deleted = ledger.deleteTransaction(last.id)
        let deletion = try #require(deleted)
        ledger.put(last) // it came back another way
        ledger.undo(deletion)
        #expect(ledger.transactions.count == sample.transactions.count)
        ledger = Ledger()
        ledger.undo(deletion)
        #expect(ledger.transactions == [last])
    }

    // covers: FR-GOL-004
    @Test func putReplacesOrAdds() {
        var ledger = Ledger()
        ledger.put(LedgerTransaction(id: "a", day: goldenDay, amount: 1))
        ledger.put(LedgerTransaction(id: "b", day: goldenDay, amount: 2))
        ledger.put(LedgerTransaction(id: "a", day: goldenDay, amount: 3))
        #expect(ledger.transactions.map(\.amount) == [3, 2])
        ledger.put(Goal(id: Goal.mainID, name: "Main", price: 5))
        ledger.put(Goal(id: "x", name: "Extra", price: 6))
        #expect(ledger.goal.name == "Main" && ledger.extraGoals.map(\.name) == ["Extra"])
        ledger.goal = Goal(id: "other", name: "Still main")
        #expect(ledger.goal.id == Goal.mainID)
    }

    // The sample in English is the same ledger with other names.
    // covers: FR-SUM-003
    @Test func theSampleSpeaksBothLanguages() {
        let other = Ledger.sample(today: goldenDay, language: .english)
        #expect(other.netWorth(today: goldenDay) == sample.netWorth(today: goldenDay))
        #expect(other.transactions == sample.transactions)
        #expect(other.goal.name == "Sample car")
    }

    @Test func anEmptyLedgerHasFiguresToo() {
        let ledger = Ledger()
        #expect(ledger.isEmpty && ledger.portfolio.isEmpty && ledger.debtOverview(today: goldenDay).isEmpty)
        #expect(ledger.months(today: goldenDay) == [MonthSummary(month: Month(goldenDay))])
        #expect(ledger.years(today: goldenDay).isEmpty)
        #expect(ledger.portfolio.target == nil)
        #expect(!ledger.portfolio.hasNoReturn)
        #expect(ledger.netWorth(today: goldenDay).goalAccount == nil)
    }
}
