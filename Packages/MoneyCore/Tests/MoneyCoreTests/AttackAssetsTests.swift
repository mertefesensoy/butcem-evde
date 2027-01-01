import Foundation
import Testing
@testable import MoneyCore

// Purchases, sales, rates and totals over long made-up histories.
struct AttackAssetsTests {
    private static func isClose(_ a: Decimal?, _ b: Decimal) -> Bool {
        guard let a else { return false }
        return (a - b).magnitude <= max(b.magnitude * n("0.00000001"), n("0.00000001"))
    }

    // A crypto asset over sixty purchases and sales, with eight places, free units and specks of dust. Every
    // rate is known, so the lira cost must be known after each step, and right.
    // covers: FR-AST-002, FR-AST-003, FR-AST-004
    @Test(arguments: 1...60)
    func alongHistoryKeepsItsCost(seed: Int) {
        var dice = Dice(seed), edit = AssetEdit()
        edit.kind = .crypto
        edit.currency = .dollar
        edit.quantity = 1 + dice.amount(5_000, places: 8)
        edit.averageCost = n("0.0001") + dice.amount(300, places: 4)
        edit.price = 7
        edit.purchaseRate = 30
        var asset = Asset(edit, id: "a", today: goldenDay)
        var units = edit.quantity, dollars = edit.quantity * edit.averageCost, lira = dollars * 30
        for step in 0..<60 {
            if dice.int(0...2) > 0 {
                let quantity = n("0.00000001") + dice.amount(dice.pick([0, 0, 3, 900, 2_000_000]), places: 8)
                let price = dice.int(0...5) == 0 ? 0 : n("0.0001") + dice.amount(300, places: 4), rate = 1 + dice.amount(45, places: 4)
                asset = asset.adding(Lot(day: goldenDay, quantity: quantity, unitPrice: price, rate: rate))
                units += quantity
                dollars += quantity * price
                lira += quantity * price * rate
            } else {
                var sale = AssetEdit(asset)
                sale.quantity = (units * Decimal(dice.int(1...99)) / 100).rounded(8)
                guard sale.quantity > 0 else { continue }
                asset = asset.applying(sale, today: goldenDay)
                dollars = dollars * sale.quantity / units
                lira = lira * sale.quantity / units
                units = sale.quantity
            }
            #expect(asset.quantity == units, "step \(step)")
            #expect(Self.isClose(asset.quantity * asset.averageCost, dollars), "step \(step)")
            #expect(Self.isClose(asset.liraCost, lira), "step \(step): \(String(describing: asset.liraCost)) and not \(lira)")
            #expect(asset.applying(AssetEdit(asset), today: day("2030-01-01")) == asset)
        }
    }

    // Selling everything and starting again: the old cost and the old rate don't come back.
    // covers: FR-AST-004
    @Test func sellingEverythingAndBuyingAgain() {
        var edit = AssetEdit()
        edit.currency = .dollar
        edit.quantity = 10
        edit.averageCost = 100
        edit.purchaseRate = 30
        edit.price = 120
        let asset = Asset(edit, id: "a", today: goldenDay)
        var all = AssetEdit(asset)
        all.quantity = 0
        let sold = asset.applying(all, today: goldenDay)
        #expect(sold.quantity == 0 && sold.liraCost == 0 && sold.lots.isEmpty)
        let again = sold.adding(Lot(day: goldenDay, quantity: 2, unitPrice: 50, rate: 40))
        #expect(again.averageCost == 50 && again.liraCost == 4_000 && again.purchaseRate == 40)
        // A purchase that is no purchase.
        for quantity in [0, -1, -10, -11] as [Decimal] { #expect(asset.adding(Lot(day: goldenDay, quantity: quantity, unitPrice: 1, rate: 1)) == asset) }
    }

    // An unchanged form changes nothing, whatever the asset went through.
    // covers: FR-NUM-004, FR-AST-004
    @Test(arguments: 1...60)
    func anUnchangedFormChangesNothing(seed: Int) {
        var dice = Dice(seed)
        for asset in Ledger.random(&dice, today: goldenDay).assets {
            #expect(asset.applying(AssetEdit(asset), today: day("2030-01-01")) == asset)
            #expect(asset.priced(at: asset.price, today: day("2030-01-01")) == asset)
        }
    }

    // The totals against the demo's formulas (`Hesap.swift`), with the rate of each purchase where the demo
    // used today's.
    // covers: FR-AST-001, FR-AST-002, FR-AST-003, FR-AST-005, FR-SUM-001, FR-GOL-001
    @Test(arguments: 1...80)
    func totalsAreTheSumOfTheirParts(seed: Int) {
        var dice = Dice(seed)
        let ledger = Ledger.random(&dice, today: goldenDay), rate = ledger.settings.dollarRate
        func value(_ x: Asset) -> Decimal { x.quantity * x.price * (x.currency == .dollar ? rate : 1) }
        func total(_ list: [Asset]) -> Decimal { list.reduce(0) { $0 + value($1) } }
        let portfolio = ledger.assets.filter { !$0.inGoalAccount && $0.kind != .crypto && $0.kind != .cash }
        let known = portfolio.filter { $0.currency == .lira || (rate > 0 && $0.liraCost != nil) }
        #expect(ledger.portfolio.value == total(portfolio))
        #expect(ledger.portfolio.leftOut == portfolio.count - known.count)
        let expected = known.reduce(Decimal(0)) { sum, x in
            let paid = x.currency == .lira ? x.quantity * x.averageCost : x.lots.reduce(Decimal(0)) { $0 + $1.quantity * $1.unitPrice * ($1.rate ?? 0) }
            return sum + value(x) - paid + x.dividends * (x.currency == .dollar ? rate : 1)
        }
        #expect(ledger.portfolio.totalReturn == expected)

        let net = ledger.netWorth(today: goldenDay)
        #expect(net.assets == total(ledger.assets))
        #expect(net.parts.map(\.value).reduce(0, +) + (net.goalAccount ?? 0) == net.assets, "the parts make the whole")
        // Money in hand, added up in another way than the app does.
        func sum(_ kind: TransactionKind) -> Decimal {
            ledger.transactions.filter { $0.kind == kind && $0.day <= goldenDay }.map(\.amount).reduce(0, +)
        }
        #expect(net.cash == ledger.settings.openingCash.map { $0 + sum(.income) + sum(.sale) - sum(.spending) - sum(.investment) })
        #expect(net.owned - net.owed == net.amount && net.owned >= 0 && net.owed >= 0)
        #expect(net.amount == net.assets + (net.cash ?? 0) - ledger.debts.reduce(Decimal(0)) { $0 + $1.status(today: goldenDay).remainingAmount })
        #expect(ledger.goalProgress.saved == ledger.goal.saved + total(ledger.assets.filter(\.inGoalAccount)))
        #expect(ledger.isDollarRateMissing == (rate == 0 && ledger.assets.contains { $0.currency == .dollar }))
    }

    // Without today's rate every figure leaves the dollar assets out, and says so.
    // covers: FR-AST-001, FR-AST-003, FR-SUM-001, FR-GOL-001
    @Test func withoutADollarRateEveryFigureLeavesDollarsOut() {
        var ledger = Ledger(), lira = Ledger()
        for (i, kind) in AssetKind.allCases.enumerated() {
            for currency in Currency.allCases {
                for inGoal in [false, true] {
                    var edit = AssetEdit(inGoalAccount: inGoal)
                    edit.kind = kind
                    edit.currency = currency
                    edit.quantity = 3
                    edit.averageCost = 10
                    edit.price = 20
                    edit.dividends = 1
                    edit.purchaseRate = 30
                    let asset = Asset(edit, id: "\(i)\(currency)\(inGoal)", today: goldenDay)
                    ledger.assets.append(asset)
                    if currency == .lira { lira.assets.append(asset) }
                }
            }
        }
        ledger.goal = Goal(price: 1_000)
        lira.goal = ledger.goal
        #expect(ledger.isDollarRateMissing && !lira.isDollarRateMissing)
        #expect(ledger.netWorth(today: goldenDay) == lira.netWorth(today: goldenDay))
        #expect(ledger.goalProgress.saved == lira.goalProgress.saved)
        for (all, known) in [(ledger.portfolio, lira.portfolio), (ledger.goalAccount, lira.goalAccount), (ledger.allHoldings, lira.allHoldings)] {
            #expect(all.value == known.value && all.totalReturn == known.totalReturn && all.gainRatio == known.gainRatio && all.cost == known.cost)
            #expect(all.isPartial && !known.isPartial && !all.hasNoReturn && all.leftOut == known.holdings.count)
        }
        #expect(ledger.allHoldings.holdings.filter { $0.asset.currency == .dollar }.allSatisfy {
            $0.missingRate == .today && $0.gain == nil && $0.gainRatio == nil && $0.value == 0 && $0.dividends == 0 && $0.ownValue > 0
        })
        let snapshot = WidgetSnapshot(ledger, today: goldenDay)
        #expect(snapshot.isDollarRateMissing && snapshot.netWorth(on: goldenDay) == lira.netWorth(today: goldenDay).amount)
    }

    // 0.1 ten times, into the goal and as purchases.
    // covers: FR-NUM-001, FR-GOL-003, FR-AST-004
    @Test func tenTimesATenth() {
        var ledger = Ledger()
        ledger.put(Goal(id: "x", name: "X", price: 1))
        for _ in 0..<10 {
            ledger.addToGoal(amount: n("0.1"), today: goldenDay)
            ledger.addToGoal("x", amount: n("0.1"), today: goldenDay)
        }
        #expect(ledger.assets.count == 1 && ledger.assets[0].quantity.exactText == "1")
        #expect(ledger.goalAccount.value == 1 && ledger.extraGoalProgress[0].isReached && ledger.extraGoalProgress[0].level.isFull)
        for amount in [0, -1] as [Decimal] { ledger.addToGoal(amount: amount, today: goldenDay) }
        ledger.addToGoal("nobody", amount: 5, today: goldenDay)
        #expect(ledger.goalAccount.value == 1 && ledger.recordCount == 1)
    }
}
