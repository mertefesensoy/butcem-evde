import MoneyCore
import SwiftUI
import Testing
import UIKit
@testable import Sip

private let comma = NumberInput(separator: ","), point = NumberInput(separator: ".")
private let turkish = NumberFormat(language: .turkish), english = NumberFormat(language: .english)
private let today = Day("2026-12-29")!

/// What stands under a number field while someone types.
struct ReadingTests {
    private func reading(_ text: String, _ input: NumberInput, _ format: NumberFormat, unit: Currency? = .lira,
                         problem: FieldProblem.Reason? = nil) -> Reading {
        var number = NumberField(input: input)
        number.text = text
        return Reading(number, unit: unit, problem: problem, format: format)
    }

    // covers: FR-NUM-002, FR-NUM-003
    @Test func theValueIsWrittenInTheAppsLanguageAndReadWithTheKeypad() {
        #expect(reading("12345", comma, turkish) == .understood("12.345 TL"))
        #expect(reading("12345", point, english) == .understood("12,345 TL"))
        #expect(reading("1250,5", comma, turkish) == .understood("1.250,5 TL"))
        #expect(reading("1250,5", comma, english) == .understood("1,250.5 TL"))
        #expect(reading("12.345", point, turkish, unit: nil) == .understood("12,345"))
        #expect(reading("7,5", comma, turkish, unit: .dollar) == .understood("7,5 USD"))
    }

    // covers: FR-NUM-003
    @Test func nothingIsRedWhileTyping() {
        #expect(reading("", comma, turkish) == .nothing)
        for text in ["1.234", "abc", String(repeating: "9", count: 19)] {
            guard case .unclear = reading(text, comma, turkish) else {
                Issue.record("\(text) should be unclear")
                continue
            }
        }
        guard case .wrong = reading("", comma, turkish, problem: .number(.empty)) else {
            Issue.record("a refused field should be wrong")
            return
        }
    }
}

/// The new-record form without its screen.
struct TransactionDraftTests {
    private func draft(_ kind: TransactionKind = .spending, amount: String = "") -> TransactionDraft {
        var draft = TransactionDraft(new: kind, day: today, input: comma)
        draft.amount.text = amount
        return draft
    }

    // covers: FR-TRX-001, FR-TRX-006
    @Test func anAmountAndACategoryAreEnough() throws {
        var draft = draft(amount: "1250,5")
        draft.choose(TransactionCategory(.groceries))
        draft.note = "  pazar  "
        var ledger = Ledger()
        try draft.change(today: today)(&ledger)
        let record = try #require(ledger.transactions.first)
        #expect(record.amount == Decimal(exact: "1250.5") && record.kind == .spending && record.day == today)
        #expect(record.category == TransactionCategory(.groceries) && record.note == "pazar")
    }

    @Test func theFirstWrongFieldIsNamed() {
        #expect(throws: FieldProblem(.amount, .number(.empty))) { try draft().change(today: today) }
        #expect(throws: FieldProblem(.amount, .number(.zero))) { try draft(amount: "0").change(today: today) }
        #expect(throws: FieldProblem(.category, .noCategory)) { try draft(amount: "5").change(today: today) }
    }

    // covers: FR-NUM-004
    @Test(arguments: [comma, point])
    func openingAndSavingChangesNothing(input: NumberInput) throws {
        for amount in ["0.1", "1250.5", "12345678.99", "33.3333333333"] {
            let record = LedgerTransaction(id: "a", day: today, kind: .income, category: TransactionCategory(stored: "Kira geliri"),
                                           note: "Aralık", amount: try #require(Decimal(exact: amount)))
            var ledger = Ledger()
            ledger.put(record)
            let before = ledger
            let draft = TransactionDraft(record, input: input)
            #expect(!draft.differs(from: draft))
            try draft.change(today: today)(&ledger)
            #expect(ledger == before)
        }
    }

    // covers: FR-TRX-001
    @Test func everyKindRemembersItsOwnCategory() {
        var draft = draft()
        draft.choose(TransactionCategory(.rent))
        draft.group = .income
        #expect(draft.kind == .income && draft.category == nil)
        draft.choose(TransactionCategory(.salary))
        draft.group = .spending
        #expect(draft.category == TransactionCategory(.rent))
        draft.group = .others
        #expect(draft.kind == .transfer && draft.category == nil)
        draft.kind = .carryOver
        #expect(draft.category == TransactionCategory(.fromLastMonth), "a kind with one category has it chosen")
        draft.group = .income
        draft.group = .others
        #expect(draft.kind == .carryOver)
    }

    // covers: FR-TRX-005
    @Test func theMostUsedCategoriesComeFirstAndOtherIsInSight() {
        let ledger = Ledger.sample(today: today)
        #expect(draft().offered(in: ledger) == [.electricity, .rent, .other, .cardPayment, .groceries, .transport].map { TransactionCategory($0) })
        var draft = draft()
        draft.chooseFromList(TransactionCategory(.health))
        #expect(draft.offered(in: ledger).first == TransactionCategory(.health))
        #expect(draft.offered(in: ledger).contains(.other) && draft.offered(in: ledger).count == 6)
        #expect(self.draft(.sale).offered(in: ledger) == [TransactionCategory(.investmentSale)])
    }

    @Test func aPersonsOwnWordsAreInTheFullList() {
        var ledger = Ledger()
        ledger.put(LedgerTransaction(day: today, category: TransactionCategory(stored: "Kedi maması"), amount: 5))
        ledger.put(LedgerTransaction(day: today, category: TransactionCategory(.rent), amount: 5))
        #expect(draft().ownCategories(in: ledger) == [TransactionCategory(stored: "Kedi maması")])
        #expect(draft(.income).ownCategories(in: ledger).isEmpty)
    }

    @Test func onlyWhatWouldBeLostCountsAsAChange() {
        let start = draft()
        var changed = start
        changed.group = .income
        #expect(!changed.differs(from: start))
        changed.amount.text = "5"
        #expect(changed.differs(from: start))
    }
}

/// How the category chips are laid out.
struct ChipTests {
    // covers: FR-TRX-005
    @Test func otherStaysWhenChipsAreDropped() {
        let six = [BuiltInCategory.health, .electricity, .rent, .cardPayment, .other, .groceries].map { TransactionCategory($0) }
        let choices = CategoryChips.choices(six)
        #expect(choices.map(\.count) == [6, 5, 4, 3])
        #expect(choices.allSatisfy { $0.contains(.other) })
        #expect(CategoryChips.rowsInOrder(six)[1] == .other)
    }

    @Test func aRowTakesWhatFits() {
        #expect(ChipFlow.rows([100, 100, 100], in: 208, gap: 8) == [0..<2, 2..<3])
        #expect(ChipFlow.rows([300], in: 100, gap: 8) == [0..<1])
        #expect(ChipFlow.rows([], in: 100, gap: 8).isEmpty)
        #expect(ChipFlow.narrowestWidth([100, 100, 100, 100], rows: 3, gap: 8) == 208)
        #expect(ChipFlow.narrowestWidth([100, 150, 100], rows: 3, gap: 8) == 150)
    }

    @MainActor
    @Test func theAmountShrinksToHalfAndNoFurther() {
        let short = AmountField.Fit("2400", unit: "TL", largest: 56, width: 358)
        #expect(short.size == 56)
        let long = AmountField.Fit("12345678,99", unit: "TL", largest: 56, width: 358)
        #expect(long.size < 56 && long.size > 28)
        let longest = AmountField.Fit(String(repeating: "8", count: 40), unit: "TL", largest: 56, width: 358)
        #expect(longest.size == 28 && longest.fieldWidth < 358)
    }
}

/// The asset form and the purchase form without their screens.
struct AssetDraftTests {
    private let sample = Ledger.sample(today: today)
    private var coin: Asset { sample.assets[4] }

    private func bought(_ asset: Asset, _ quantity: Decimal, at price: Decimal, rate: Decimal? = nil) -> Asset {
        asset.adding(Lot(day: today, quantity: quantity, unitPrice: price, rate: rate))
    }

    // covers: FR-AST-002, FR-NUM-004
    @Test func openingAndSavingChangesNothing() throws {
        for asset in sample.assets + [bought(coin, 50, at: 8, rate: 39), bought(sample.assets[0], 100, at: 128)] {
            #expect(try AssetDraft(asset, input: comma).asset(today: today) == asset)
        }
    }

    // covers: FR-AST-002
    @Test func aNewDollarAssetKeepsItsPurchaseRate() throws {
        var draft = AssetDraft(new: .stock, inGoalAccount: true, input: comma)
        draft.name = " ABC "
        draft.currency = .dollar
        draft.quantity.text = "10"
        draft.price.text = "7,5"
        draft.cost.text = "9"
        #expect(try draft.asset(today: today).purchaseRate == nil, "an unknown rate stays unknown")
        draft.rate.text = "32"
        let asset = try draft.asset(today: today)
        #expect(asset.name == "ABC" && asset.purchaseRate == 32 && asset.inGoalAccount && asset.priceDay == today)
        draft.currency = .lira
        #expect(try draft.asset(today: today).purchaseRate == nil)
    }

    @Test func theFirstWrongFieldIsNamed() {
        var draft = AssetDraft(new: .fund, inGoalAccount: false, input: comma)
        #expect(throws: FieldProblem(.name, .emptyName)) { try draft.asset(today: today) }
        draft.name = "Fon"
        #expect(throws: FieldProblem(.quantity, .number(.empty))) { try draft.asset(today: today) }
        draft.quantity.text = "3"
        #expect(throws: FieldProblem(.price, .number(.empty))) { try draft.asset(today: today) }
        draft.price.text = "4"
        #expect(throws: Never.self) { try draft.asset(today: today) }
    }

    @Test func cashNeedsOnlyANameAndAnAmount() throws {
        var draft = AssetDraft(new: .cash, inGoalAccount: false, input: comma)
        draft.name = "Kasa"
        draft.quantity.text = "15000"
        let cash = try draft.asset(today: today)
        #expect(sample.holding(cash).ownValue == 15_000 && cash.price == 1)
    }

    // covers: FR-AST-004
    @Test func theFormSaysWhenPurchasesBecomeOne() {
        var draft = AssetDraft(bought(coin, 50, at: 8, rate: 39), input: comma)
        #expect(draft.purchases == 2 && !draft.joinsPurchases(today: today))
        draft.quantity.text = "100"
        #expect(!draft.joinsPurchases(today: today), "a smaller quantity keeps them")
        draft.quantity.text = "500"
        #expect(draft.joinsPurchases(today: today))
    }

    // covers: FR-AST-004
    @Test func aPurchaseShowsTheNewAverage() throws {
        var draft = PurchaseDraft(sample.assets[0], today: today, input: comma)
        #expect(draft.newAverage == nil)
        draft.quantity.text = "100"
        #expect(draft.newAverage == nil)
        draft.price.text = "128"
        #expect(draft.newAverage == Decimal(exact: "101.6"))
        #expect(try draft.bought(today: today).averageCost == Decimal(exact: "101.6"))
        #expect(try draft.bought(today: today).quantity == 500)
    }

    // covers: FR-AST-003
    @Test func aPurchaseWithoutARateIsNotGuessed() throws {
        var draft = PurchaseDraft(coin, today: today, input: comma)
        draft.quantity.text = "10"
        draft.price.text = "8"
        #expect(try draft.bought(today: today).purchaseRate == nil)
        draft.rate.text = "40"
        #expect(try draft.bought(today: today).purchaseRate != nil)
    }
}

/// How far ahead a form lets a record be dated. The arithmetic of the year is tested in MoneyCore.
struct DateLimitTests {
    private let limit = Day("2027-12-29")!, beyond = Day("2027-12-30")!, far = Day("2062-12-29")!
    private let tooFar = FieldProblem(.day, .tooFarAhead)

    private func plan(from day: Day) -> Debt { Debt(id: "d", name: "Plan", count: 3, monthly: 5, firstPayment: day) }
    private func record(on day: Day) -> LedgerTransaction {
        LedgerTransaction(id: "a", day: day, category: TransactionCategory(.rent), amount: 5)
    }

    // covers: FR-CAL-003
    @Test func aNewRecordCanBeOneYearAheadAndNoMore() throws {
        var draft = TransactionDraft(new: .spending, day: today, input: comma), ledger = Ledger()
        draft.amount.text = "5"
        draft.choose(TransactionCategory(.rent))
        #expect(draft.latestDay(today: today) == limit)
        draft.day = beyond
        #expect(throws: tooFar) { try draft.change(today: today) }
        draft.day = limit
        try draft.change(today: today)(&ledger)
        #expect(ledger.transactions.map(\.day) == [limit])
    }

    /// The asset is old, the purchase is new.
    // covers: FR-CAL-003, FR-AST-004
    @Test func aPurchaseCanBeOneYearAheadAndNoMore() throws {
        let asset = Ledger.sample(today: today).assets[0].adding(Lot(day: far, quantity: 1, unitPrice: 95))
        var draft = PurchaseDraft(asset, today: today, input: comma)
        draft.quantity.text = "1"
        draft.price.text = "95"
        #expect(draft.latestDay(today: today) == limit)
        draft.day = beyond
        #expect(throws: tooFar) { try draft.bought(today: today) }
        draft.day = limit
        #expect(try draft.bought(today: today).lots.suffix(2).map(\.day) == [far, limit])
    }

    // covers: FR-CAL-003
    @Test func aNewPlanCanStartOneYearAheadAndNoLater() throws {
        var draft = DebtDraft(newOn: today, input: comma)
        draft.name = "Plan"
        draft.monthly.text = "5"
        draft.count.text = "24"
        #expect(draft.latestFirstPayment(today: today) == limit)
        draft.firstPayment = beyond
        #expect(throws: tooFar) { try draft.debt(today: today) }
        draft.firstPayment = limit
        #expect(try draft.debt(today: today).paymentDay(23).text == "2029-11-29", "the later instalments have no limit")
    }

    /// Editing something else about an old record leaves its day alone.
    // covers: FR-CAL-003
    @Test func anOldRecordFarAheadKeepsItsDay() throws {
        var ledger = Ledger()
        ledger.put(record(on: far))
        var draft = TransactionDraft(ledger.transactions[0], input: comma)
        #expect(draft.latestDay(today: today) == far, "its calendar reaches it")
        draft.amount.text = "7"
        try draft.change(today: today)(&ledger)
        #expect(ledger.transactions.map(\.day) == [far] && ledger.transactions.map(\.amount) == [7])
        draft.day = far.adding(days: 1)
        #expect(throws: tooFar) { try draft.change(today: today) }
        draft.day = today
        try draft.change(today: today)(&ledger)
        #expect(ledger.transactions.map(\.day) == [today], "a wrong year can be put right")
    }

    // covers: FR-CAL-003
    @Test func anOldPlanFarAheadKeepsItsFirstPayment() throws {
        var ledger = Ledger()
        ledger.put(plan(from: far))
        var draft = DebtDraft(ledger.debts[0], input: comma)
        #expect(draft.latestFirstPayment(today: today) == far)
        draft.monthly.text = "7"
        try draft.change(today: today)(&ledger)
        #expect(ledger.debts.map(\.firstPayment) == [far] && ledger.debts.map(\.monthly) == [7])
        draft.firstPayment = far.adding(days: 1)
        #expect(throws: tooFar) { try draft.debt(today: today) }
    }

    /// Otherwise a second look would be the way around the limit.
    // covers: FR-CAL-003
    @Test func anOldRecordOfTodayCannotMoveBeyondTheYear() {
        var draft = TransactionDraft(record(on: today), input: comma), debt = DebtDraft(plan(from: today), input: comma)
        #expect(draft.latestDay(today: today) == limit && debt.latestFirstPayment(today: today) == limit)
        draft.day = beyond
        debt.firstPayment = beyond
        #expect(throws: tooFar) { try draft.change(today: today) }
        #expect(throws: tooFar) { try debt.debt(today: today) }
    }

    /// Past midnight the year ends a day later. When the clock goes back, a day that was fine is refused, not moved.
    // covers: FR-CAL-003, FR-CAL-002
    @Test func theYearFollowsTheClock() throws {
        var draft = TransactionDraft(new: .spending, day: limit, input: comma)
        draft.amount.text = "5"
        draft.choose(TransactionCategory(.rent))
        #expect(draft.latestDay(today: today.adding(days: 1)) == beyond)
        #expect(throws: Never.self) { try draft.change(today: today) }
        #expect(throws: tooFar) { try draft.change(today: today.adding(days: -1)) }
    }
}

/// The calendar that iOS draws for a date. It shows a day outside its range as another one and doesn't say so.
@MainActor
struct DayRowTests {
    @MainActor @Observable
    final class Chosen {
        var day: Day
        init(_ day: Day) { self.day = day }
    }

    private func calendar(in view: UIView) -> UIDatePicker? {
        if let picker = view as? UIDatePicker { return picker }
        for child in view.subviews {
            if let picker = calendar(in: child) { return picker }
        }
        return nil
    }

    /// Asks until there is an answer, for ten seconds at most: a window fills itself in its own time.
    private func wait<Found>(for look: () -> Found?) async throws -> Found? {
        for _ in 0..<100 {
            if let found = look() { return found }
            try await Task.sleep(for: .milliseconds(100))
        }
        return nil
    }

    // covers: FR-CAL-003
    @Test(arguments: [
        ("2026-12-29", "2027-12-29", "2027-12-29"), // a new record
        ("2062-12-29", "2062-12-29", "2062-12-29"), // an old one far ahead
        ("2027-12-29", "2027-12-28", "2027-12-29"), // the phone's clock went back
    ])
    func itEndsAtTheLatestDayAndMovesNone(dayText: String, latestText: String, endText: String) async throws {
        let day = Day(dayText)!, latest = Day(latestText)!, end = Day(endText)!, chosen = Chosen(day)
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let model = AppModel(store: LedgerStore(folder: folder), defaults: UserDefaults(suiteName: UUID().uuidString)!,
                             clock: { today }, publish: { _ in true })
        let row = DayRow(name: "Tarih", day: Bindable(chosen).day, latest: latest).environment(model).environment(FormFocus())
        let scene = try await wait { UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first }
        let window = UIWindow(windowScene: try #require(scene))
        window.rootViewController = UIHostingController(rootView: row)
        window.isHidden = false
        defer { window.isHidden = true }
        let found = try await wait { calendar(in: window) }
        let picker = try #require(found, "the row has no UIDatePicker any more")
        #expect(picker.maximumDate.map { Day($0) } == end)
        #expect((picker.minimumDate ?? .distantPast) < Day("1990-01-01")!.date(), "the past stays open")
        #expect(Day(picker.date) == day && chosen.day == day)
    }
}

/// Prices, debts and goals without their screens.
struct OtherDraftTests {
    private let sample = Ledger.sample(today: today)

    // covers: FR-AST-004
    @Test func onlyAChangedPriceGetsTodaysDate() throws {
        let later = Day("2027-01-05")!
        var draft = PricesDraft(sample, input: comma), ledger = sample
        #expect(draft.rows.count == 6)
        // Cash has no price.
        var withCash = sample, account = AssetEdit()
        account.kind = .cash
        account.quantity = 5
        withCash.assets.append(Asset(account, today: today))
        #expect(PricesDraft(withCash, input: comma).rows.map(\.id) == draft.rows.map(\.id))
        let i = try #require(draft.rows.firstIndex { $0.id == "sample-asset-1" })
        draft.rows[i].price.text = "130"
        try draft.change(today: later)(&ledger)
        #expect(ledger.assets[0].price == 130 && ledger.assets[0].priceDay == later)
        #expect(ledger.assets[1] == sample.assets[1] && ledger.settings.dollarRate == 40)
    }

    @Test func anEmptiedPriceIsAMistakeButAnEmptiedRateIsNot() throws {
        var draft = PricesDraft(sample, input: comma), ledger = sample
        draft.dollarRate.text = ""
        try draft.change(today: today)(&ledger)
        #expect(ledger.settings.dollarRate == 0)
        draft.rows[0].price.text = ""
        #expect(throws: FieldProblem(.priceOf(draft.rows[0].id), .number(.empty))) { try draft.change(today: today) }
    }

    @Test func aDebtShowsHowFarItIs() throws {
        var draft = DebtDraft(sample.debts[0], input: comma)
        #expect(try draft.debt(today: today) == sample.debts[0])
        let status = try #require(draft.status(today: today))
        #expect(status.paid == 4 && status.remainingAmount == 12_000)
        for count in ["0", "601", "2,5", "abc"] {
            draft.count.text = count
            #expect(throws: FieldProblem(.count, .notACount)) { try draft.debt(today: today) }
            #expect(draft.status(today: today) == nil)
        }
        draft.count.text = "600"
        #expect(try draft.debt(today: today).count == 600)
    }

    @Test func aGoalNeedsANameAndAPrice() throws {
        var ledger = sample
        #expect(!GoalDraft(sample.goal, input: comma).isNew && GoalDraft(Ledger().goal, input: comma).isNew)
        var draft = GoalDraft(nil, input: comma)
        #expect(!draft.isMain)
        #expect(throws: FieldProblem(.name, .emptyName)) { try draft.change() }
        draft.name = "Bisiklet"
        #expect(throws: FieldProblem(.price, .number(.empty))) { try draft.change() }
        draft.price.text = "20000"
        try draft.change()(&ledger)
        #expect(ledger.extraGoals.count == 2 && ledger.goal == sample.goal)
        try GoalDraft(sample.goal, input: comma).change()(&ledger)
        #expect(ledger.goal == sample.goal)
    }
}
