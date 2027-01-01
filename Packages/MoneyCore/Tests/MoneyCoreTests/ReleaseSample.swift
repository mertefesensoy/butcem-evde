import Foundation
import MoneyCore

/// The ledger that every release is asked to write, and what a release says about a ledger (FR-STO-007).
///
/// `scripts/releases/samples.sh` compiles this file together with the core of each release, so it may only use what is
/// `public`. What an older release doesn't have stands behind `#if`; `Fixtures/releases/releases.txt` names the flags
/// of each. Once a release is out, nothing it writes or says here may change: a new field goes behind a new flag.
enum ReleaseSample {
    static let writtenOn = Day("2026-12-29")!
    /// Totals move with the calendar, so they are asked for three days. The last one is a leap day.
    static let days = [writtenOn, Day("2027-01-31")!, Day("2028-02-29")!]

    /// By the name of the file.
    static var ledgers: [String: Ledger] {
        var ledger = records
        #if BEFORE_CASH
        return ["sample": ledger]
        #else
        // Somebody who came from build 1 and hasn't chosen yet how money in hand starts.
        ledger.settings.openingCash = nil
        let notChosen = ledger
        ledger.setCashInHand(number("-12400.5"), today: writtenOn)
        return ["sample": ledger, "not-chosen": notChosen]
        #endif
    }

    private static func number(_ text: String) -> Decimal { Decimal(exact: text)! }

    // MARK: Everything a release can store

    private static var records: Ledger {
        var ledger = Ledger()
        ledger.transactions = transactions
        ledger.assets = assets
        ledger.debts = debts
        ledger.settings = LedgerSettings(dollarRate: number("41.2375"), assetTarget: 100_000)
        ledger.goal = Goal(id: Goal.mainID, name: "Yeni araç", price: 900_000, monthlySaving: 12_000, saved: number("350000.75"))
        ledger.extraGoals = [
            Goal(id: "goal-trip", name: "Yaz tatili ☀️", price: 60_000, monthlySaving: 3_000, saved: 21_000),
            Goal(id: "goal-no-price", name: "Kenarda dursun", saved: number("99.99")),
        ]
        return ledger
    }

    private static var transactions: [LedgerTransaction] {
        var all: [LedgerTransaction] = []
        // Every kind with every category of its own, going back 14 months.
        for kind in TransactionKind.allCases {
            for category in kind.builtInCategories {
                let n = all.count
                all.append(LedgerTransaction(id: "all-\(n + 1)", day: writtenOn.adding(days: -12 * n), kind: kind,
                                             category: TransactionCategory(category), amount: Decimal(1_000 + 137 * n) + number("0.25")))
            }
        }
        func add(_ id: String, _ day: String, _ kind: TransactionKind, _ category: String, _ amount: String, _ note: String = "") {
            all.append(LedgerTransaction(id: id, day: Day(day)!, kind: kind, category: TransactionCategory(stored: category), note: note, amount: number(amount)))
        }
        add("own-category", "2026-12-28", .spending, "Çocuğun okulu \"özel\" 🎒", "4250.5", "Öğle yemeği = 2 kişi; \\ / \"iki\"\nİkinci satır ş ı ğ 🍋")
        add("longest-note", "2026-12-27", .income, "Maaş", "84500", String(repeating: "ğ", count: TextLimit.note))
        // An id as the app makes them, and two records that differ in nothing else.
        add("6F9619FF-8B86-D011-B42D-00C04FC964FF", "2026-12-26", .spending, "Market", "55")
        add("7F9619FF-8B86-D011-B42D-00C04FC964FF", "2026-12-26", .spending, "Market", "55")
        add("smallest", "2026-12-25", .spending, "Diğer", "0.01")
        add("largest", "2026-12-24", .transfer, "Hesaplar arası transfer", "999999999999.99")
        add("leap-day", "2024-02-29", .income, "Ek gelir", "1200")
        add("long-ago", "1999-12-31", .spending, "Kira", "75")
        // Days to come. Build 1 had no limit, and what is there keeps its day (FR-CAL-003).
        add("next-month", "2027-01-15", .income, "Maaş", "90000")
        add("next-leap-day", "2028-02-29", .investment, "Hisse alımı", "7500")
        add("years-ahead", "2031-05-17", .spending, "Vergi ve sigorta", "3100.4")
        return all
    }

    private static func asset(_ id: String, _ name: String, _ kind: AssetKind, _ quantity: String, cost: String, price: String,
                              currency: Currency = .lira, rate: String? = nil, dividends: String = "0", inGoalAccount: Bool = false) -> Asset {
        var edit = AssetEdit(inGoalAccount: inGoalAccount)
        edit.name = name
        edit.kind = kind
        edit.currency = currency
        edit.quantity = number(quantity)
        edit.averageCost = number(cost)
        edit.purchaseRate = rate.map(number)
        edit.price = number(price)
        edit.dividends = number(dividends)
        return Asset(edit, id: id, today: writtenOn)
    }

    private static var assets: [Asset] {
        var all = AssetKind.allCases.enumerated().map { n, kind in
            asset("kind-\(n + 1)", "Örnek \(kind.rawValue)", kind, "\(10 + n).5", cost: "\(90 + n)", price: "\(101 + n).25", dividends: "\(n)")
        }
        all.append(asset("dollar-rate", "Örnek Coin", .crypto, "120", cost: "9", price: "7.5", currency: .dollar, rate: "32", dividends: "3.25"))
        // "Kur bilgisi yok": the rate on the day of the purchase isn't known, and must stay unknown.
        all.append(asset("dollar-no-rate", "Örnek Hisse USD", .stock, "10", cost: "187.35", price: "201.4", currency: .dollar))
        let dollarLots = asset("dollar-lots", "Örnek Coin 2", .crypto, "0", cost: "0", price: "80000", currency: .dollar)
            .adding(Lot(day: Day("2025-02-28"), quantity: number("0.5"), unitPrice: number("61250.75"), rate: number("36.45")))
            .adding(Lot(day: Day("2026-06-30"), quantity: number("0.125"), unitPrice: 71_000, rate: number("40.9")))
        all.append(dollarLots)
        // One purchase with its rate and one without: what was paid in lira stays unknown, and isn't counted as nothing.
        all.append(asset("dollar-mixed", "Örnek Coin 3", .crypto, "4", cost: "150", price: "180", currency: .dollar)
            .adding(Lot(day: Day("2026-09-30"), quantity: 2, unitPrice: 165, rate: number("42.1"))))
        // 32 ÷ 3: an average that no decimal holds exactly.
        let liraLots = asset("lira-lots", "Örnek Fon", .fund, "0", cost: "0", price: "12.345")
            .adding(Lot(day: Day("2026-01-31"), quantity: 1, unitPrice: 10))
            .adding(Lot(day: Day("2026-02-28"), quantity: 2, unitPrice: 11))
        all.append(liraLots.priced(at: number("12.5"), today: Day("2026-12-01")!))
        // Part of it was sold: every purchase shrinks by the same share.
        let bought = asset("partly-sold", "Örnek Hisse D", .stock, "0", cost: "0", price: "151")
            .adding(Lot(day: Day("2026-03-31"), quantity: 100, unitPrice: 140))
            .adding(Lot(day: nil, quantity: 200, unitPrice: 155))
        var sale = AssetEdit(bought)
        sale.quantity = 70
        all.append(bought.applying(sale, today: writtenOn))
        all.append(asset("all-sold", "Örnek Hisse E", .stock, "0", cost: "12", price: "14"))
        all.append(asset("tiny", String(repeating: "ş", count: TextLimit.short), .other, "0.00000012", cost: "4000000", price: "4123456.78"))
        all.append(asset("goal-stock", "Örnek Hisse C", .stock, "300", cost: "140", price: "151", inGoalAccount: true))
        // What "Para ekle" on the main goal makes.
        all.append(asset("goal-cash", "Birikim", .cash, "20000", cost: "1", price: "1", inGoalAccount: true))
        return all
    }

    private static var debts: [Debt] {
        func debt(_ id: String, _ name: String, _ kind: DebtKind, _ count: Int, _ monthly: String, _ first: String) -> Debt {
            Debt(id: id, name: name, kind: kind, count: count, monthly: number(monthly), firstPayment: Day(first)!)
        }
        return [
            debt("card", "Telefon taksiti", .card, 9, "2400", "2026-09-10"),
            // The 31st falls back to a short month's last day.
            debt("card-31", "Beyaz eşya", .card, 6, "1850.75", "2026-10-31"),
            debt("loan", "İhtiyaç kredisi", .loan, 24, "3900", "2026-02-10"),
            debt("finished", "Eski borç", .other, 1, "500", "2025-01-01"),
            debt("longest", "Konut kredisi", .loan, 600, "12.5", "2020-02-29"),
            debt("not-begun", "Yeni taksit", .other, 3, "333.33", "2027-03-15"),
        ]
    }

    // MARK: What a release says about a ledger

    /// Every record and every total, one `key = value` each. A key is there once. Records are numbered, so their order counts too.
    static func lines(_ ledger: Ledger) -> [String] {
        var lines: [String] = []
        func line(_ key: String, _ values: String...) { lines.append("\(key) = \(values.joined(separator: " | "))") }

        line("transactions", say(ledger.transactions.count))
        for (n, x) in ledger.transactions.enumerated() {
            line("transaction \(n + 1)", quoted(x.id), say(x.day), x.kind.rawValue, quoted(x.category.stored), quoted(x.note), say(x.amount))
        }
        line("assets", say(ledger.assets.count))
        for (n, x) in ledger.assets.enumerated() {
            line("asset \(n + 1)", quoted(x.id), quoted(x.name), x.kind.rawValue, x.currency.rawValue, "quantity " + say(x.quantity), "cost " + say(x.averageCost),
                 "price " + say(x.price), "on " + say(x.priceDay), "dividends " + say(x.dividends), "goal account " + say(x.inGoalAccount))
            line("asset \(n + 1) purchases", say(x.lots.count))
            for (m, lot) in x.lots.enumerated() {
                line("asset \(n + 1) purchase \(m + 1)", say(lot.day), say(lot.quantity), say(lot.unitPrice), "rate " + say(lot.rate))
            }
            let holding = ledger.holding(x)
            line("asset \(n + 1) is worth", say(holding.value), "cost " + say(holding.cost), "gain " + say(holding.gain),
                 "dividends " + say(holding.dividends), "missing " + say(holding.missingRate))
        }
        line("debts", say(ledger.debts.count))
        for (n, x) in ledger.debts.enumerated() {
            line("debt \(n + 1)", quoted(x.id), quoted(x.name), x.kind.rawValue, say(x.count), say(x.monthly), say(x.firstPayment))
        }
        line("settings", "dollar " + say(ledger.settings.dollarRate), "target " + say(ledger.settings.assetTarget))
        line("goals", say(ledger.extraGoals.count + 1))
        for (n, x) in ([ledger.goal] + ledger.extraGoals).enumerated() {
            line("goal \(n + 1)", quoted(x.id), quoted(x.name), say(x.price), say(x.monthlySaving), say(x.saved))
        }

        for (name, group) in [("portfolio", ledger.portfolio), ("goal account", ledger.goalAccount), ("all assets", ledger.allHoldings)] {
            line(name, say(group.value), "cost " + say(group.cost), "gain " + say(group.gain), "dividends " + say(group.dividends),
                 "return " + say(group.totalReturn), "left out " + say(group.leftOut))
        }
        for (n, progress) in ([ledger.goalProgress] + ledger.extraGoalProgress).enumerated() {
            line("goal \(n + 1) progress", "saved " + say(progress.saved), "left " + say(progress.remaining), "share " + say(short(progress.ratio)),
                 "months " + say(progress.timeLeft()?.months))
        }
        for day in days { lines += totals(ledger, on: day) }
        #if !BEFORE_CASH
        line("money in hand began with", say(ledger.settings.openingCash))
        for day in days { line("money in hand on \(day)", say(ledger.cashInHand(today: day))) }
        #endif
        return lines
    }

    private static func totals(_ ledger: Ledger, on day: Day) -> [String] {
        var lines: [String] = []
        func line(_ key: String, _ values: String...) { lines.append("on \(day): \(key) = \(values.joined(separator: " | "))") }

        let net = ledger.netWorth(today: day)
        line("net worth", say(net.amount))
        line("owned and owed", say(net.owned), say(net.owed))
        line("parts", net.parts.map { "\($0.kind.rawValue) \($0.value)" }.joined(separator: ", "), "goal account " + say(net.goalAccount))

        let debts = ledger.debtOverview(today: day)
        line("debt", say(debts.total), "cards " + say(debts.cardTotal))
        line("card plan", debts.cardPlan.map { "\(say($0.month)) \($0.amount)" }.joined(separator: ", "))
        for (n, status) in ledger.debtStatuses(today: day).enumerated() {
            line("plan \(n + 1)", quoted(status.id), "paid " + say(status.paid), "left " + say(status.remainingAmount), "next " + say(status.nextPayment))
        }
        line("main goal reached", say(ledger.goalProgress.reachedMonth(today: day)))

        let months = ledger.months(today: day).filter(\.hasRecords)
        line("months with records", say(months.count))
        for month in months {
            line("month \(say(month.month))", "income " + say(month.income), "spending " + say(month.spending), "investment " + say(month.investment),
                 "left " + say(month.left))
        }
        for year in ledger.years(today: day) {
            line("year \(year.year)", "income " + say(year.income), "spending " + say(year.spending), "investment " + say(year.investment),
                 "months " + say(year.monthsWithRecords), "average spending " + say(short(year.averageSpending)))
        }
        let categories = ledger.categories(in: Month(day), kinds: TransactionKind.counted)
        line("categories this month", categories.map { "\(quoted($0.category.stored)) \($0.total)" }.joined(separator: ", "))
        return lines
    }

    // MARK: Writing it down

    private static func say(_ value: (some Any)?) -> String { value.map { "\($0)" } ?? "none" }
    private static func say(_ month: Month?) -> String { month.map { "\($0.year)-\($0.number)" } ?? "none" }
    private static func quoted(_ text: String) -> String {
        "\"" + text.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\n", with: "\\n") + "\""
    }
    /// A quotient has up to 38 digits, and the last ones aren't a promise.
    private static func short(_ value: Decimal) -> Decimal {
        var value = value, result = Decimal()
        NSDecimalRound(&result, &value, 8, .plain)
        return result
    }
}
