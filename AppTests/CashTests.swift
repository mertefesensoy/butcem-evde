import Foundation
import MoneyCore
import Testing
@testable import Sip

private let today = Day("2026-12-29")!

/// "Eldeki para" in the app. Its arithmetic is in MoneyCore's `CashInHandTests`.
@MainActor
struct CashTests {
    /// The app with the sample open: nothing is written.
    private func app() -> AppModel {
        let name = "CashTests-\(UUID().uuidString)"
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(name, isDirectory: true)
        return AppModel(store: LedgerStore(folder: folder), defaults: UserDefaults(suiteName: name)!, language: .turkish, showsSample: true,
                        clock: { today }, publish: { _ in true })
    }

    private func record(_ amount: Decimal, _ category: BuiltInCategory, kind: TransactionKind = .investment, on day: Day = today) -> LedgerTransaction {
        LedgerTransaction(day: day, kind: kind, category: TransactionCategory(category), amount: amount)
    }

    // MARK: The question

    /// Zero is an answer, but nothing typed is none.
    // covers: FR-CSH-002
    @Test func theQuestionTakesZeroButNotNothing() throws {
        var field = NumberField(input: NumberInput(separator: ","))
        #expect(throws: FieldProblem(.amount, .number(.empty))) { try field.answered(.amount) }
        field.text = "0"
        #expect(try field.answered(.amount) == 0)
        field.text = "98000,5"
        #expect(try field.answered(.amount) == Decimal(exact: "98000.5"))
        field.text = "çok"
        #expect(throws: FieldProblem(.amount, .number(.notANumber))) { try field.answered(.amount) }
    }

    // MARK: After an investment record

    // covers: FR-CSH-005
    @Test(arguments: [(BuiltInCategory.stockPurchase, AssetKind.stock), (.goldPurchase, .gold), (.currencyPurchase, .currency), (.otherInvestment, .other), (.investmentAccount, .stock)])
    func theBarOffersWhatWasBought(category: BuiltInCategory, asset: AssetKind) {
        let model = app(), bought = record(10_000, category)
        #expect(model.change { $0.put(bought) })
        let round = model.undoRound
        model.offerAsset(for: bought)
        #expect(model.offeredInvestment?.amount == 10_000 && model.offeredInvestment?.asset == asset)
        #expect(model.undoRound > round, "its time starts")
        #expect(model.ledger.cashInHand(today: today) == 5_000)
        model.stopOfferingUndo()
        #expect(model.offeredInvestment == nil)
    }

    /// Nothing has left money in hand then, so the bar must not say so.
    // covers: FR-CSH-005
    @Test func theBarSaysNothingWhenNothingLeft() {
        let model = app()
        model.offerAsset(for: record(5, .groceries, kind: .spending))
        model.offerAsset(for: record(5, .investmentSale, kind: .sale))
        model.offerAsset(for: record(5, .stockPurchase, on: Day("2026-12-30")!))
        #expect(model.offeredInvestment == nil)
        model.change { $0.settings.openingCash = nil }
        model.offerAsset(for: record(5, .stockPurchase))
        #expect(model.offeredInvestment == nil)
    }

    // covers: FR-CSH-005, FR-STO-004
    @Test func anotherChangeTakesTheOfferAway() {
        let model = app(), bought = record(10_000, .stockPurchase)
        func offer() {
            model.change { $0.put(bought) }
            model.offerAsset(for: bought)
            #expect(model.offeredInvestment != nil)
        }
        offer()
        #expect(model.change { $0.put(record(5, .groceries, kind: .spending)) } && model.offeredInvestment == nil)
        offer()
        #expect(model.deleteTransaction(bought.id) && model.offeredInvestment == nil && model.offeredDeletion != nil)
        offer()
        model.openSample()
        #expect(model.offeredInvestment == nil)
    }

    // MARK: The goal

    // covers: FR-GOL-003, FR-GOL-005, FR-CSH-001
    @Test func moneyForTheGoalComesFromMoneyInHandAndGoesBack() throws {
        let model = app(), worth = model.ledger.netWorth(today: today).amount
        #expect(model.addMoney(5_000, to: Goal.mainID))
        #expect(model.ledger.cashInHand(today: today) == 10_000 && model.ledger.netWorth(today: today).amount == worth)
        #expect(model.undoLast())
        #expect(model.ledger.cashInHand(today: today) == 15_000 && model.ledger.netWorth(today: today).amount == worth)
        let trip = try #require(model.ledger.extraGoals.first)
        #expect(model.addMoney(5_000, to: trip.id))
        #expect(model.ledger.cashInHand(today: today) == 15_000, "a further goal isn't part of net worth")
    }

    // MARK: A restore

    // covers: FR-BAK-002, FR-CSH-003
    @Test func thePreviewNamesTheOpeningAmount() throws {
        func line(_ old: Decimal?, _ new: Decimal) throws -> RestoreSummary.Line {
            var here = Ledger.sample(today: today), theirs = here
            here.settings.openingCash = old
            theirs.settings.openingCash = new
            let summary = RestoreSummary(RestorePlan(try Backup.read(Backup.write(theirs), today: today), into: here), language: .turkish)
            #expect(summary.settings.count == 1)
            return try #require(summary.settings.first)
        }
        let first = try line(nil, 0), second = try line(1_500, -20)
        #expect(first.name == "Eldeki paranın başlangıcı" && first.now == "Yok" && first.backup == "0 TL")
        #expect(second.now == "1.500,00 TL" && second.backup == "-20,00 TL")
    }

    // MARK: The states for the pictures

    @Test func thePicturesShowTheStateTheyAreNamedAfter() {
        func cash(_ sheet: AppSheet) -> Decimal? {
            let model = app()
            sheet.prepare(model)
            #expect((model.offeredInvestment != nil) == (sheet == .investedMoney))
            return model.ledger.cashInHand(today: today)
        }
        #expect(cash(.undecidedCash) == nil && cash(.cashBelowZero) == -12_400)
        #expect(cash(.investedMoney) == 5_000 && cash(.cashInHand) == 15_000 && cash(.emptyDebts) == 0)
    }
}
