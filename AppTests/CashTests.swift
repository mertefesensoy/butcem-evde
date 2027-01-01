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
        #expect(model.leftMoneyInHand(bought), "Siri says it too")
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
        let ahead = record(5, .stockPurchase, on: Day("2026-12-30")!)
        model.offerAsset(for: ahead)
        #expect(!model.leftMoneyInHand(ahead))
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

    /// The sample with 5.000 put aside, and the asset that holds it.
    private func withGoalMoney() throws -> (model: AppModel, asset: Asset) {
        let model = app()
        #expect(model.addMoney(5_000, to: Goal.mainID))
        let found = model.ledger.assets.first(where: \.isGoalCash)
        return (model, try #require(found))
    }

    // covers: FR-CSH-006, FR-STO-004, FR-STO-005
    @Test func deletingGoalMoneyAsksWhereItGoes() throws {
        let (model, asset) = try withGoalMoney(), before = model.ledger
        let question = DeleteQuestion(asset, countsCash: true, language: .turkish)
        #expect(question.title == "Birikim silinsin mi?" && question.returnButton == "Eldeki paraya ekle ve sil" && question.button == "Yalnızca varlığı sil")
        #expect(question.message == "5.000 TL hedef hesabından çıkar. Sildikten hemen sonra geri alabilirsin.")
        #expect(model.deleteAssetReturningMoney(asset.id))
        #expect(model.ledger.cashInHand(today: today) == 15_000 && model.ledger.netWorth(today: today).amount == 214_400)
        #expect(model.undoDeletion() && model.ledger == before)
        #expect(model.deleteAsset(asset.id) && model.ledger.netWorth(today: today).amount == 209_400)
        // Nowhere to go, or not goal money: the question has one button.
        #expect(DeleteQuestion(asset, countsCash: false, language: .turkish).returnButton == nil)
        #expect(DeleteQuestion(before.assets[0], countsCash: true, language: .turkish).returnButton == nil)
    }

    // covers: FR-CSH-006
    @Test func lessGoalMoneyGoesBackUnlessThePersonSaysNo() throws {
        let (model, asset) = try withGoalMoney(), input = NumberInput(separator: ",")
        func lowered(to text: String, returnsMoney: Bool) throws -> (cash: Decimal?, worth: Decimal) {
            var draft = AssetDraft(asset, input: input), ledger = model.ledger
            draft.quantity.text = text
            draft.returnsMoney = returnsMoney
            try draft.change(today: today)(&ledger)
            return (ledger.cashInHand(today: today), ledger.netWorth(today: today).amount)
        }
        let back = try lowered(to: "3000", returnsMoney: true), gone = try lowered(to: "3000", returnsMoney: false)
        #expect(back.cash == 12_000 && back.worth == 214_400)
        #expect(gone.cash == 10_000 && gone.worth == 212_400)
        // More than before is a correction: nobody said where it came from.
        let more = try lowered(to: "6000", returnsMoney: true)
        #expect(more.cash == 10_000 && more.worth == 215_400)
        var draft = AssetDraft(asset, input: input)
        #expect(draft.takenFromGoal == nil)
        draft.quantity.text = "3000"
        #expect(draft.takenFromGoal == 2_000)
        draft.inGoalAccount = false
        #expect(draft.takenFromGoal == nil, "it only moves to another account")
    }

    /// One function gives the card its figure and the clipboard its text.
    // covers: FR-CPY-001, FR-CSH-001
    @Test func theCopiedFigureIsNetWorth() {
        let model = app()
        func copied() -> String { NetWorthLake.copied(model.ledger.netWorth(today: today), language: .turkish) }
        #expect(copied() == "214.400 TL")
        model.change { $0.setCashInHand(-12_400, today: today) }
        #expect(copied() == "187.000 TL")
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
