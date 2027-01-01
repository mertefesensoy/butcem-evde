import Foundation
import Testing
import MoneyCore

/// The numbers a person can read in the App Store pictures, worked out from the sample and compared with
/// `store/numbers.json`, which the pictures are checked against (scripts/store/art/build.mjs).
/// covers: the store pack's promise that every picture shows what the app really calculates.
struct StorePictureTests {
    private static let today = Day("2026-12-29")!
    private static let format = NumberFormat(language: .turkish)
    /// The clock Apple's own pictures show. The simulator's status bar is set to it.
    private static let statusBar = "9:41"

    private static func written() throws -> [String: [String: String]] {
        var root = URL(fileURLWithPath: #filePath)
        for _ in 0..<5 { root.deleteLastPathComponent() }
        let data = try Data(contentsOf: root.appendingPathComponent("store/numbers.json"))
        let file = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        return file.compactMapValues { $0 as? [String: String] }
    }

    private static func exact(_ value: Decimal) -> String { format.twoPlaces(value) + " TL" }

    @Test func everyNumberInThePicturesIsTheSamples() throws {
        let today = Self.today, format = Self.format, ledger = Ledger.sample(today: today), month = Month(today)
        let worth = ledger.netWorth(today: today), debts = ledger.debtOverview(today: today), plans = debts.cards + debts.others
        func part(_ kind: AssetKind) -> String { format.lira(worth.parts.first { $0.kind == kind }?.value ?? 0) }

        // Panel 2 is the moment after 45.000 TL went into the goal.
        var fuller = ledger
        fuller.addToGoal(amount: 45_000, today: today)
        let goal = fuller.goalProgress

        let summary = ledger.summary(of: month), spending = ledger.categories(in: month, kinds: [.spending]).prefix(3)
        let holdings = ledger.portfolio.holdings.sorted { $0.value > $1.value }.prefix(4)
        let nextPayment = try #require(debts.cardPlan.first)

        var panels: [String: [String: String]] = [
            "1": [
                "statusBar": Self.statusBar, "netWorth": format.lira(worth.amount), "owned": format.lira(worth.owned), "debt": format.lira(worth.debt),
                "stocks": part(.stock), "gold": part(.gold), "funds": part(.fund), "crypto": part(.crypto), "cash": format.lira(try #require(worth.cash)),
                "goalAccount": format.lira(worth.goalAccount ?? 0), "month": month.name(in: .turkish),
            ],
            "2": [
                "goalPrice": format.lira(goal.goal.price), "goalShare": format.progress(goal.level),
                "goalMonth": try #require(goal.reachedMonth(today: today)).whenText(in: .turkish),
                "goalTime": try #require(goal.timeLeft()).text(in: .turkish), "goalMonthly": format.lira(goal.goal.monthlySaving),
                "saved": format.lira(goal.saved), "remaining": format.lira(goal.remaining),
            ],
            "3": [
                "monthResult": format.signedLira(summary.left), "savingsRate": format.percent(try #require(summary.savingsRate)),
                "income": format.lira(summary.income), "spending": format.lira(summary.spending), "investment": format.lira(summary.investment),
            ],
            "4": [
                "statusBar": Self.statusBar, "debt": format.lira(debts.total), "cardTotal": Self.exact(debts.cardTotal),
                "nextMonth": nextPayment.month.name(in: .turkish), "nextMonthAmount": Self.exact(nextPayment.amount),
            ],
            "5": [
                "portfolio": format.lira(ledger.portfolio.value), "return": format.signedLira(ledger.portfolio.totalReturn),
                "oldestPrice": try #require(ledger.portfolio.holdings.compactMap(\.asset.priceDay).min()).longText(in: .turkish),
                "assetTarget": format.lira(ledger.settings.assetTarget),
            ],
            "6": ["year": String(month.year)],
        ]
        for (i, category) in spending.enumerated() { panels["3"]?["category\(i + 1)"] = format.lira(category.total) }
        for (i, plan) in plans.enumerated() {
            panels["4"]?["debt\(i + 1)Left"] = Self.exact(plan.remainingAmount)
            panels["4"]?["debt\(i + 1)Paid"] = "\(plan.paid)/\(plan.debt.count)"
            panels["4"]?["debt\(i + 1)ToPay"] = "\(plan.debt.count - plan.paid)"
            panels["4"]?["debt\(i + 1)Monthly"] = Self.exact(plan.debt.monthly)
        }
        for (i, holding) in holdings.enumerated() {
            panels["5"]?["asset\(i + 1)Value"] = format.lira(holding.value)
            panels["5"]?["asset\(i + 1)Gain"] = format.percent(try #require(holding.gainRatio), signed: true)
            panels["5"]?["asset\(i + 1)Share"] = format.percent(try #require(holding.targetShare))
        }

        for (i, listed) in ledger.monthsToList(today: today).reversed().prefix(7).enumerated() {
            panels["6"]?["month\(i + 1)Result"] = format.signedLira(listed.left)
            panels["6"]?["month\(i + 1)Income"] = format.lira(listed.income)
            panels["6"]?["month\(i + 1)Spending"] = format.lira(listed.spending)
        }

        let written = try Self.written()
        #expect(written.keys.sorted() == panels.keys.sorted())
        for (panel, numbers) in panels {
            for (name, value) in numbers { #expect(written[panel]?[name] == value, "panel \(panel), \(name)") }
            #expect(written[panel]?.count == numbers.count, "panel \(panel) has a number that nothing works out")
        }
    }
}
