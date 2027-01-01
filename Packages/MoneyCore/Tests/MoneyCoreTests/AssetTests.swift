import Foundation
import Testing
@testable import MoneyCore

struct AssetTests {
    /// 10 units bought at 100 dollars when a dollar was 30 lira.
    static func dollarAsset(rate: Decimal? = 30, dividends: Decimal = 0) -> Asset {
        var edit = AssetEdit()
        edit.name = "X"
        edit.currency = .dollar
        edit.quantity = 10
        edit.averageCost = 100
        edit.price = 100
        edit.purchaseRate = rate
        edit.dividends = dividends
        return Asset(edit, id: "x", today: goldenDay)
    }
    static func ledger(_ assets: [Asset], rate: Decimal = 40) -> Ledger {
        var ledger = Ledger()
        ledger.assets = assets
        ledger.settings.dollarRate = rate
        return ledger
    }

    // What the demo shows for the same asset: cost 40.000, gain 0 (`DemoDefects`, defect 1).
    // covers: FR-AST-002
    @Test func theExchangeGainIsPartOfTheReturn() {
        let ledger = Self.ledger([Self.dollarAsset()])
        let holding = ledger.holding(ledger.assets[0])
        #expect(holding.value == 40_000)
        #expect(holding.cost == 30_000)
        #expect(holding.gain == 10_000)
        #expect(holding.gainRatio.map { turkish.percent($0) } == "%33,3")
        #expect(holding.ownGain == 0)
        #expect(holding.missingRate == nil)
        #expect(ledger.portfolio.totalReturn == 10_000)
        #expect(!ledger.portfolio.isPartial)
    }

    // covers: FR-AST-003
    @Test func aMissingPurchaseRateIsNeverGuessed() {
        let unknown = Self.dollarAsset(rate: nil, dividends: 5)
        var edit = AssetEdit()
        edit.quantity = 1
        edit.averageCost = 10
        edit.price = 15
        let ledger = Self.ledger([unknown, Asset(edit, id: "tl", today: goldenDay)])
        let holding = ledger.holding(unknown)
        #expect(holding.missingRate == .purchase)
        #expect(holding.cost == nil)
        #expect(holding.gain == nil)
        #expect(holding.gainRatio == nil)
        #expect(holding.value == 40_000, "the value needs only today's rate")
        #expect(holding.ownCost == 1000, "the gain in dollars is still known")
        #expect(holding.ownGain == 0)
        // Its dividends stay out of the lira return too.
        #expect(ledger.portfolio.totalReturn == 5)
        #expect(ledger.portfolio.leftOut == 1)
        #expect(ledger.portfolio.isPartial)
        #expect(!ledger.portfolio.hasNoReturn)
        #expect(Self.ledger([unknown]).portfolio.hasNoReturn)
        #expect(ledger.portfolio.value == 40_015, "the value of the portfolio is complete")
    }

    // In the demo both the value and the cost were zero then. With a stored rate the cost is real, so
    // without this rule the asset would look like a total loss.
    // covers: FR-AST-002, FR-AST-003
    @Test func withoutTodaysRateThereIsNoLiraGain() {
        let ledger = Self.ledger([Self.dollarAsset()], rate: 0)
        #expect(ledger.isDollarRateMissing)
        #expect(ledger.holding(ledger.assets[0]).missingRate == .today)
        #expect(ledger.holding(ledger.assets[0]).gain == nil)
        #expect(ledger.portfolio.totalReturn == 0)
        #expect(ledger.portfolio.isPartial)
        #expect(!Self.ledger([Self.dollarAsset()]).isDollarRateMissing)
    }

    // covers: FR-AST-002, FR-AST-004
    @Test func everyPurchaseKeepsItsOwnRate() {
        let asset = Self.dollarAsset().adding(Lot(day: goldenDay, quantity: 10, unitPrice: 200, rate: 40))
        #expect(asset.lots.count == 2)
        #expect(asset.quantity == 20)
        #expect(asset.averageCost == 150)
        #expect(asset.liraCost == 110_000)
        // 110.000 lira for 3.000 dollars.
        #expect(asset.purchaseRate?.exactText == "36.6666666666667")
    }

    // covers: FR-AST-003, FR-AST-004
    @Test func onePurchaseWithoutARateMakesTheCostUnknown() {
        #expect(Self.dollarAsset().adding(Lot(day: goldenDay, quantity: 1, unitPrice: 100)).liraCost == nil)
        let later = Self.dollarAsset(rate: nil).adding(Lot(day: goldenDay, quantity: 1, unitPrice: 100, rate: 40))
        #expect(later.liraCost == nil)
        #expect(later.lots.count == 2, "what was there before is kept as a purchase without a day or a rate")
        #expect(later.lots.first == Lot(day: nil, quantity: 10, unitPrice: 100))
    }

    // covers: FR-AST-004
    @Test func aRepeatingAverageKeepsTheLots() {
        var asset = Self.dollarAsset()
        for price in [7, 11, 13] as [Decimal] { asset = asset.adding(Lot(day: goldenDay, quantity: n("0.7"), unitPrice: price, rate: 35)) }
        #expect(asset.lots.count == 4)
        #expect(asset.liraCost == 30_000 + n("0.7") * 31 * 35)
    }

    // covers: FR-AST-004, FR-NUM-004
    @Test func savingAnUnchangedFormKeepsTheLots() {
        let asset = Self.dollarAsset().adding(Lot(day: goldenDay, quantity: 3, unitPrice: 77, rate: 41))
        #expect(asset.applying(AssetEdit(asset), today: day("2027-01-05")) == asset)
        var edit = AssetEdit(asset)
        edit.name = " Y "
        edit.inGoalAccount = true
        let renamed = asset.applying(edit, today: day("2027-01-05"))
        #expect(renamed.lots == asset.lots)
        #expect(renamed.name == "Y")
        #expect(renamed.priceDay == goldenDay, "the price didn't change, so its date doesn't either")
    }

    // covers: FR-AST-004
    @Test func aSmallerQuantityShrinksEveryLotByTheSameShare() {
        let asset = Self.dollarAsset().adding(Lot(day: goldenDay, quantity: 20, unitPrice: 200, rate: 40))
        var edit = AssetEdit(asset)
        edit.quantity = 7 // of 30, which doesn't divide evenly
        let smaller = asset.applying(edit, today: goldenDay)
        #expect(smaller.lots.count == 2)
        #expect(smaller.lots.sum(\.quantity) == 7)
        #expect(smaller.averageCost == asset.averageCost)
        #expect(smaller.purchaseRate?.rounded(8) == asset.purchaseRate?.rounded(8))
        #expect(smaller.liraCost?.rounded(4) == (asset.liraCost! * 7 / 30).rounded(4))
    }

    // covers: FR-AST-004
    @Test func anyOtherEditBecomesOnePurchase() {
        let asset = Self.dollarAsset().adding(Lot(day: goldenDay, quantity: 10, unitPrice: 200, rate: 40))
        var edit = AssetEdit(asset)
        edit.quantity = 40
        edit.averageCost = 75
        edit.purchaseRate = 33
        #expect(asset.applying(edit, today: goldenDay).lots == [Lot(day: nil, quantity: 40, unitPrice: 75, rate: 33)])
        edit.purchaseRate = nil
        #expect(asset.applying(edit, today: goldenDay).liraCost == nil)
        // Changing only the rate also counts: the person knows better.
        edit = AssetEdit(asset)
        edit.purchaseRate = 35
        #expect(asset.applying(edit, today: goldenDay).liraCost == 105_000)
    }

    // covers: FR-AST-002
    @Test func lotsThatContradictTheAssetAreDropped() {
        func asset(quantity: Decimal, cost: Decimal) -> Asset {
            Asset(id: "a", name: "A", kind: .stock, currency: .dollar, quantity: quantity, averageCost: cost,
                  lots: [Lot(day: nil, quantity: 10, unitPrice: 100, rate: 30)], price: 1, priceDay: nil)
        }
        #expect(asset(quantity: 10, cost: 100).liraCost == 30_000)
        #expect(asset(quantity: 11, cost: 100).liraCost == nil)
        #expect(asset(quantity: 10, cost: 101).liraCost == nil)
    }

    @Test func whatCostNothingNeedsNoRate() {
        var edit = AssetEdit()
        edit.currency = .dollar
        edit.quantity = 5
        edit.price = 2
        #expect(Asset(edit, today: goldenDay).liraCost == 0)
        #expect(Self.dollarAsset().adding(Lot(day: goldenDay, quantity: 5, unitPrice: 0)).liraCost == 30_000)
    }

    @Test func cashIsWorthOnePerUnit() {
        var edit = AssetEdit()
        edit.kind = .cash
        edit.quantity = 500
        edit.averageCost = 3
        edit.price = 7
        edit.dividends = 9
        let cash = Asset(edit, today: goldenDay)
        #expect(cash.price == 1 && cash.averageCost == 1 && cash.dividends == 0)
        #expect(Ledger().holding(cash).value == 500)
    }

    // covers: FR-AST-001
    @Test func thePortfolioLeavesOutCryptoCashAndTheGoalAccount() throws {
        let ledger = try Ledger.beforeCash()
        #expect(ledger.portfolio.holdings.map(\.value) == [51_200, 47_200, 46_000, 43_800])
        #expect(ledger.holdings(of: .crypto).value == 36_000)
        #expect(ledger.holdings(of: .cash).value == 15_000)
        #expect(ledger.goalAccount.value == 45_300)
        #expect(ledger.portfolio.target == 400_000)
        #expect(ledger.portfolio.targetShare == n("0.4705"))
        #expect(ledger.portfolio.holdings[0].targetShare == n("0.512"))
        #expect(ledger.goalAccount.gain == 3_300)
        // The sample's dollar asset lost 180 dollars and still gained 1.440 lira.
        let coin = Ledger.sample(today: goldenDay).holdings(of: .crypto).holdings[0]
        #expect(coin.ownGain == -180)
        #expect(coin.gain == 1_440)
    }

    @Test func onlyAPriceThatChangedGetsTodaysDate() {
        var ledger = Ledger.sample(today: goldenDay)
        let later = day("2027-01-02")
        ledger.updatePrices(dollarRate: 41, prices: ["sample-asset-1": 130, "sample-asset-2": 184, "nobody": 1], today: later)
        #expect(ledger.settings.dollarRate == 41)
        #expect(ledger.assets[0].price == 130 && ledger.assets[0].priceDay == later)
        #expect(ledger.assets[1].priceDay == goldenDay)
        #expect(ledger.assets.count == 6)
    }
}
