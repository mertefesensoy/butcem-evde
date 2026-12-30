import Foundation
import Testing
@testable import MoneyCore

// Leap days, short months, year ends, long plans, clocks that change and other keypads.
struct AttackDatesTests {
    /// The same calendar once more, written the slow and obvious way.
    private static func length(_ year: Int, _ month: Int) -> Int {
        switch month {
        case 2: year % 400 == 0 || (year % 4 == 0 && year % 100 != 0) ? 29 : 28
        case 4, 6, 9, 11: 30
        default: 31
        }
    }
    private static func text(_ year: Int, _ month: Int, _ day: Int) -> String { String(format: "%04d-%02d-%02d", year, month, day) }

    /// The payment days of a plan as the demo gets them: month by month, the day cut to the month's length.
    private static func paymentDays(_ debt: Debt) -> [String] {
        var year = debt.firstPayment.year, month = debt.firstPayment.month
        return (0..<debt.count).map { _ in
            defer { month += 1; if month > 12 { month = 1; year += 1 } }
            return text(year, month, min(debt.firstPayment.day, length(year, month)))
        }
    }

    // Every day from 1899 to 2101, one after the other, over 1900 and 2100, which have no 29 February.
    // covers: FR-CAL-001
    @Test func everyDayOfTwoCenturies() {
        var year = 1899, month = 1, dayOfMonth = 1
        let start = day("1899-01-01")
        var offset = 0
        while year < 2102 {
            let expected = Self.text(year, month, dayOfMonth)
            if start.adding(days: offset).text != expected || Day(expected)?.text != expected {
                Issue.record("day \(offset) should be \(expected)")
                return
            }
            dayOfMonth += 1
            if dayOfMonth > Self.length(year, month) { dayOfMonth = 1; month += 1 }
            if month > 12 { month = 1; year += 1 }
            offset += 1
        }
        #expect(start.adding(days: offset).adding(days: -offset) == start)
    }

    // An instalment due today counts as paid, tomorrow's doesn't: on the day before, the day itself and the
    // day after of every instalment, for plans that begin on every awkward day.
    // covers: FR-DBT-001, FR-CAL-001
    @Test(arguments: ["2028-02-29", "2027-01-31", "2027-12-31", "2026-08-30", "2027-01-29", "2027-01-01", "2099-11-30", "2026-12-29"], [1, 2, 14, 600])
    func aPlanIsPaidDayByDay(first: String, count: Int) {
        let debt = Debt(id: "d", name: "D", count: count, monthly: n("10.01"), firstPayment: day(first)), expected = Self.paymentDays(debt)
        #expect((0..<count).map { debt.paymentDay($0).text } == expected)
        #expect(debt.status(today: day(first).adding(days: -1)).paid == 0)
        for i in stride(from: 0, to: count, by: count > 14 ? 37 : 1) {
            let due = day(expected[i])
            let before = debt.status(today: due.adding(days: -1)), on = debt.status(today: due), after = debt.status(today: due.adding(days: 1))
            #expect(before.paid == i && on.paid == i + 1 && after.paid == i + 1)
            #expect(before.nextPayment == due)
            #expect(on.remainingAmount == Decimal(count - i - 1) * n("10.01"))
            #expect(on.nextPayment?.text == (i + 1 < count ? expected[i + 1] : nil))
        }
        let last = debt.status(today: day(expected[count - 1]))
        #expect(last.isFinished && last.level.isFull && last.remainingAmount == 0 && last.lastPayment.text == expected[count - 1])
        #expect(!debt.status(today: last.lastPayment.adding(days: -1)).level.isFull)
    }

    // The first payment at both ends of the calendar.
    // covers: FR-DBT-001, FR-DBT-002
    @Test func plansFarInThePastAndTheFuture() {
        var ledger = Ledger()
        ledger.debts = [Debt(id: "old", name: "Old", count: 600, monthly: 1, firstPayment: day("0001-01-31")),
                        Debt(id: "far", name: "Far", count: 600, monthly: 2, firstPayment: day("9999-12-31")),
                        Debt(id: "none", name: "None", count: 0, monthly: 4, firstPayment: goldenDay.adding(days: 1))]
        #expect(ledger.debts[2].count == 1)
        let overview = ledger.debtOverview(today: goldenDay)
        #expect(overview.finished.map(\.id) == ["old"])
        #expect(overview.total == 1_204)
        #expect(overview.cardPlan.count == 601)
        #expect(overview.cardPlan.map(\.amount).reduce(0, +) == 1_204)
        #expect(overview.cardPlan.last?.month == Month(year: 9999, month: 12).adding(599))
        let snapshot = WidgetSnapshot(ledger, today: goldenDay)
        #expect(snapshot.nextPayments(on: goldenDay).map(\.debtID) == ["none"])
        #expect(WidgetSnapshot(data: snapshot.data) == snapshot)
    }

    // The card plan adds up to the cards' remaining total on every day, and holds no month twice.
    // covers: FR-DBT-002
    @Test(arguments: 1...40)
    func theCardPlanIsWhatTheCardsStillCost(seed: Int) {
        var dice = Dice(seed)
        let ledger = Ledger.random(&dice, today: goldenDay)
        for _ in 0..<5 {
            let today = goldenDay.adding(days: dice.int(-900...900)), overview = ledger.debtOverview(today: today)
            let cards = ledger.debts.filter { $0.kind == .card }
            var expected: [String: Decimal] = [:]
            for card in cards { for due in Self.paymentDays(card) where due > today.text { expected[String(due.prefix(7)), default: 0] += card.monthly } }
            #expect(Dictionary(uniqueKeysWithValues: overview.cardPlan.map { (String($0.month.day(1).text.prefix(7)), $0.amount) }) == expected)
            #expect(overview.cardPlan.map(\.amount).reduce(0, +) == overview.cardTotal)
            #expect(overview.total == ledger.debts.reduce(Decimal(0)) { $0 + Decimal(Self.paymentDays($1).count { $0 > today.text }) * $1.monthly })
            #expect(overview.cardPlan.allSatisfy { (0...1).contains($0.shareOfLargest) })
        }
    }

    // A day keeps its place where clocks change, at midnight in Beirut and Asunción and by half an hour on
    // Lord Howe, and at both edges of the world.
    // covers: FR-CAL-001, FR-CAL-002
    @Test(arguments: ["Asia/Beirut", "America/Asuncion", "Africa/Cairo", "Australia/Lord_Howe", "Europe/Istanbul", "Pacific/Kiritimati", "Pacific/Pago_Pago"])
    func aDayStaysTheSameDayWhereClocksChange(name: String) throws {
        let zone = try #require(TimeZone(identifier: name))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        for offset in 0..<800 {
            let here = day("2023-01-01").adding(days: offset), noon = here.date(in: zone)
            #expect(Day(noon, in: zone) == here)
            // The first moment of the day, and the last one before it.
            let first = calendar.startOfDay(for: noon)
            #expect(Day(first, in: zone) == here)
            #expect(Day(first.addingTimeInterval(-1), in: zone) == here.adding(days: -1))
        }
    }

    // The first of January belongs to the new year, the 31st of December to the old one.
    // covers: FR-TRX-004, FR-TRX-002
    @Test func theTurnOfTheYear() {
        var ledger = Ledger()
        ledger.transactions = [
            LedgerTransaction(day: day("2026-12-31"), kind: .income, amount: 100), LedgerTransaction(day: day("2027-01-01"), kind: .income, amount: 300),
            LedgerTransaction(day: day("2027-01-01"), kind: .carryOver, amount: 9_999), LedgerTransaction(day: day("2027-03-01"), kind: .transfer, amount: 5),
        ]
        #expect(ledger.thisMonth(today: day("2026-12-31")).income == 100)
        #expect(ledger.thisMonth(today: day("2027-01-01")).income == 300)
        let years = ledger.years(today: day("2027-01-01"))
        #expect(years.map(\.income) == [100, 300])
        // March has only a transfer, and is still a month with a record, as in the demo.
        #expect(years.map(\.averageIncome) == [100, 150])
        let twelve = ledger.lastTwelveMonths(today: day("2027-01-01"))
        #expect(twelve.first?.month == Month(year: 2026, month: 2) && twelve.last?.month == Month(year: 2027, month: 1))
        #expect(ledger.months(today: day("2027-01-01")).last?.month == Month(year: 2027, month: 3))
    }

    // Months and years against sums made by hand, for made-up ledgers.
    // covers: FR-TRX-002, FR-TRX-003, FR-TRX-004
    @Test(arguments: 1...40)
    func monthsAndYearsAddUp(seed: Int) {
        var dice = Dice(seed)
        let ledger = Ledger.random(&dice, today: goldenDay)
        func total(_ prefix: String, _ kind: TransactionKind) -> Decimal {
            ledger.transactions.filter { $0.day.text.hasPrefix(prefix) && $0.kind == kind }.reduce(0) { $0 + $1.amount }
        }
        let months = ledger.months(today: goldenDay)
        #expect(zip(months, months.dropFirst()).allSatisfy { $0.month.adding(1) == $1.month })
        for month in months {
            let prefix = String(month.month.day(1).text.prefix(7))
            #expect(month.income == total(prefix, .income))
            #expect(month.spending == total(prefix, .spending))
            #expect(month.investment == total(prefix, .investment))
            #expect(month.hasRecords == ledger.transactions.contains { $0.day.text.hasPrefix(prefix) })
            #expect((month.savingsRate == nil) == (month.income == 0))
            for kinds in [TransactionKind.counted, TransactionKind.uncounted] {
                let categories = ledger.categories(in: month.month, kinds: kinds)
                #expect(categories.map(\.total).reduce(0, +) == kinds.reduce(Decimal(0)) { $0 + total(prefix, $1) })
                #expect(zip(categories, categories.dropFirst()).allSatisfy { $0.total >= $1.total })
            }
        }
        let used = Set(ledger.transactions.map { String($0.day.text.prefix(4)) }).sorted().suffix(2), years = ledger.years(today: goldenDay)
        #expect(years.map { "\($0.year)" } == Array(used))
        for year in years {
            let count = Set(ledger.transactions.map { String($0.day.text.prefix(7)) }.filter { $0.hasPrefix("\(year.year)") }).count
            #expect(year.monthsWithRecords == count)
            #expect(year.averageSpending == total("\(year.year)", .spending) / Decimal(count))
        }
    }

    // A record of the year 1, or of 9999, makes a long list and nothing worse.
    // covers: FR-TRX-001
    @Test func aRecordFarAway() {
        var ledger = Ledger()
        ledger.transactions = [LedgerTransaction(day: day("0001-01-01"), kind: .income, amount: 1), LedgerTransaction(day: day("9999-12-31"), amount: 2)]
        #expect(ledger.months(today: goldenDay).count == 9_999 * 12)
        #expect(ledger.years(today: goldenDay).map(\.year) == [1, 9999])
        #expect(ledger.lastTwelveMonths(today: goldenDay).allSatisfy { !$0.hasRecords })
        // The list in Aylar leaves the empty centuries out, but not this year's empty months.
        let list = ledger.monthsToList(today: goldenDay)
        #expect(list.filter { $0.month.year == 2026 }.count == 12 && list.last?.month.year == 9999)
        #expect(Set(list.map(\.month.year)) == [1, 2026, 9999])
        #expect(list.filter { $0.month.year == 9999 }.count == 1)
    }

    // One wrong digit in a year doesn't bury this month.
    // covers: FR-TRX-001
    @Test func aRecordInAWrongYearIsOneRow() {
        var ledger = Ledger.sample(today: goldenDay)
        let before = ledger.monthsToList(today: goldenDay)
        #expect(before == ledger.months(today: goldenDay))
        ledger.transactions.append(LedgerTransaction(day: day("2062-12-29"), amount: 5))
        #expect(ledger.monthsToList(today: goldenDay).map(\.month) == before.map(\.month) + [Month(year: 2062, month: 12)])
    }

    // The sample can be opened on any day of any year.
    // covers: FR-SUM-003
    @Test func theSampleOpensOnEveryDay() throws {
        for offset in stride(from: 0, to: 800, by: 7) {
            let today = day("2027-02-27").adding(days: offset), sample = Ledger.sample(today: today)
            #expect(sample.transactions.allSatisfy { $0.day <= today })
            #expect(sample.portfolio.value == 188_200 && sample.portfolio.totalReturn == 25_100)
            #expect(try Backup.read(Backup.write(sample), today: today).ledger == sample)
        }
    }
}
