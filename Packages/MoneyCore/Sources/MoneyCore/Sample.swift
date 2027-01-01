import Foundation

extension Ledger {
    /// A made-up ledger for looking around, never written to a file. The demo's and the web version's data, so
    /// the same results (FR-SUM-003). Changed here: the dollar asset has a purchase rate, there is one further
    /// goal, and the 15.000 of their current account are money in hand. None of it changes a golden number.
    public static func sample(today: Day, language: Language = .turkish) -> Ledger {
        func word(_ turkish: String, _ english: String) -> String { language == .turkish ? turkish : english }
        var ledger = Ledger()
        let now = Month(today)
        for i in 0..<16 {
            let month = now.adding(i - 15), back = 15 - i, growth = Decimal(100 + 2 * i) / 100
            func add(_ day: Int, _ kind: TransactionKind, _ category: BuiltInCategory, _ amount: Int) {
                let day = month.day(day)
                guard day <= today else { return }
                ledger.transactions.append(LedgerTransaction(
                    id: "sample-\(ledger.transactions.count + 1)", day: day, kind: kind,
                    category: TransactionCategory(category), amount: (Decimal(amount) * growth).rounded(0)))
            }
            add(1, .income, .salary, 60_000)
            add(1, .spending, .rent, 18_000)
            add(2, .investment, .stockPurchase, back % 3 == 0 ? 12_000 : 8_000)
            add(5, .spending, .groceries, 9_000 + back % 4 * 900)
            add(10, .spending, .electricity, 700)
            add(12, .income, .extraIncome, 5_000 + back % 5 * 1_200)
            add(15, .spending, .cardPayment, 11_000 + back % 6 * 1_500)
            add(20, .spending, .transport, 2_500)
        }

        func asset(_ number: Int, _ name: String, _ kind: AssetKind, _ quantity: Decimal, cost: Decimal, price: Decimal,
                   dividends: Decimal = 0, rate: Decimal? = nil, inGoalAccount: Bool = false) -> Asset {
            let currency: Currency = rate == nil ? .lira : .dollar
            let lots = rate.map { [Lot(day: now.adding(-8).day(3), quantity: quantity, unitPrice: cost, rate: $0)] } ?? []
            return Asset(id: "sample-asset-\(number)", name: name, kind: kind, currency: currency, quantity: quantity, averageCost: cost,
                         lots: lots, price: price, priceDay: today, dividends: dividends, inGoalAccount: inGoalAccount)
        }
        ledger.assets = [
            asset(1, word("Örnek Hisse A", "Sample Stock A"), .stock, 400, cost: 95, price: 128, dividends: 1_800),
            asset(2, word("Örnek Hisse B", "Sample Stock B"), .stock, 250, cost: 210, price: 184),
            asset(3, word("Örnek Fon", "Sample Fund"), .fund, 3_000, cost: 12, price: 146 / Decimal(10)),
            asset(4, word("Gram altın", "Gold, grams"), .gold, 8, cost: 4_800, price: 5_900),
            asset(5, word("Örnek Coin", "Sample Coin"), .crypto, 120, cost: 9, price: 75 / Decimal(10), rate: 32),
            asset(7, word("Örnek Hisse C", "Sample Stock C"), .stock, 300, cost: 140, price: 151, inGoalAccount: true),
        ]
        func debt(_ number: Int, _ name: String, _ kind: DebtKind, _ count: Int, _ monthly: Decimal, startedMonthsAgo: Int) -> Debt {
            Debt(id: "sample-debt-\(number)", name: name, kind: kind, count: count, monthly: monthly, firstPayment: now.adding(-startedMonthsAgo).day(10))
        }
        ledger.debts = [
            debt(1, word("Telefon taksiti", "Phone instalments"), .card, 9, 2_400, startedMonthsAgo: 3),
            debt(2, word("Beyaz eşya", "Kitchen appliances"), .card, 6, 1_850, startedMonthsAgo: 1),
            debt(3, word("İhtiyaç kredisi", "Personal loan"), .loan, 24, 3_900, startedMonthsAgo: 10),
        ]
        ledger.settings = LedgerSettings(dollarRate: 40, assetTarget: 100_000)
        ledger.setCashInHand(15_000, today: today)
        ledger.goal = Goal(id: Goal.mainID, name: word("Örnek araç", "Sample car"), price: 900_000, monthlySaving: 12_000, saved: 350_000)
        ledger.extraGoals = [Goal(id: "sample-goal-1", name: word("Örnek tatil", "Sample holiday"), price: 60_000, monthlySaving: 3_000, saved: 21_000)]
        return ledger
    }
}
