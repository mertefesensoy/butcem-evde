import MoneyCore
import SwiftUI
import Testing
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
        try draft.change()(&ledger)
        let record = try #require(ledger.transactions.first)
        #expect(record.amount == Decimal(exact: "1250.5") && record.kind == .spending && record.day == today)
        #expect(record.category == TransactionCategory(.groceries) && record.note == "pazar")
    }

    @Test func theFirstWrongFieldIsNamed() {
        #expect(throws: FieldProblem(.amount, .number(.empty))) { try draft().change() }
        #expect(throws: FieldProblem(.amount, .number(.zero))) { try draft(amount: "0").change() }
        #expect(throws: FieldProblem(.category, .noCategory)) { try draft(amount: "5").change() }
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
            try draft.change()(&ledger)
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

    /// A search that finds nothing offers the word itself as a new category.
    // covers: FR-TRX-005
    @Test func aSearchFindsCategoriesInBothLists() {
        let own = [TransactionCategory(stored: "Kedi maması")], builtIn = [BuiltInCategory.rent, .groceries].map { TransactionCategory($0) }
        #expect(CategoryPage.found(own, "kedi") == own && CategoryPage.found(builtIn, "kedi").isEmpty)
        #expect(CategoryPage.found(own, "bahçe").isEmpty && CategoryPage.found(builtIn, "bahçe").isEmpty)
        #expect(CategoryPage.found(builtIn, "") == builtIn)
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

/// The limits of names and notes, and what a form tells the rest of the app.
struct FormTextTests {
    /// What the field shows is what the record keeps, also with a character that is several units long.
    // covers: FR-TRX-001
    @Test func nothingIsCutAfterSaving() {
        #expect(String(repeating: "a", count: 81).cut(to: TextLimit.short).count == 80)
        #expect("kısa".cut(to: TextLimit.short) == "kısa")
        let family = "👨‍👩‍👧", long = String(repeating: "a", count: 78) + family
        #expect(long.cut(to: TextLimit.short) == String(repeating: "a", count: 78))
        for text in [String(repeating: "ş", count: 200), long + long] {
            let note = text.cut(to: TextLimit.note), name = text.cut(to: TextLimit.short)
            #expect(LedgerTransaction(day: today, category: TransactionCategory(.rent), note: note, amount: 1).note == note)
            #expect(Goal(id: "x", name: name).name == name)
        }
    }

    // covers: FR-TRX-001
    @Test func returnIsNoPartOfANote() {
        #expect("pazar\n".onOneLine == "pazar" && "pazar\nmanav".onOneLine == "pazar manav")
        #expect("pazar ".onOneLine == "pazar " && "".onOneLine.isEmpty)
    }

    /// A tapped widget or reminder closes a form, unless something is typed in it.
    // covers: FR-WID-001, FR-NTF-001
    @MainActor
    @Test func aFormSaysWhetherItHoldsTypedText() {
        let focus = FormFocus()
        #expect(!focus.holdsTypedText)
        focus.hasChanges = true
        #expect(focus.holdsTypedText)
        focus.isDone = true
        #expect(!focus.holdsTypedText, "saved, or thrown away on purpose")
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

    /// The arrows above the keyboard skip a field that isn't there.
    // covers: FR-AST-002
    @Test func theArrowsGoFromFieldToField() {
        var draft = AssetDraft(new: .stock, inGoalAccount: false, input: comma)
        #expect(draft.fields == [.name, .quantity, .cost, .price, .dividends])
        #expect(FormField.neighbour(of: .name, by: 1, in: draft.fields) == .quantity)
        #expect(FormField.neighbour(of: .cost, by: -1, in: draft.fields) == .quantity)
        #expect(FormField.neighbour(of: .name, by: -1, in: draft.fields) == nil)
        #expect(FormField.neighbour(of: .dividends, by: 1, in: draft.fields) == nil)
        #expect(FormField.neighbour(of: nil, by: 1, in: draft.fields) == nil)
        draft.currency = .dollar
        #expect(FormField.neighbour(of: .dividends, by: 1, in: draft.fields) == .rate)
        draft.kind = .cash
        #expect(draft.fields == [.name, .quantity])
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
        #expect(try draft.bought().averageCost == Decimal(exact: "101.6"))
        #expect(try draft.bought().quantity == 500)
    }

    // covers: FR-AST-003
    @Test func aPurchaseWithoutARateIsNotGuessed() throws {
        var draft = PurchaseDraft(coin, today: today, input: comma)
        draft.quantity.text = "10"
        draft.price.text = "8"
        #expect(try draft.bought().purchaseRate == nil)
        draft.rate.text = "40"
        #expect(try draft.bought().purchaseRate != nil)
    }
}

/// Prices, debts and goals without their screens.
struct OtherDraftTests {
    private let sample = Ledger.sample(today: today)

    // covers: FR-AST-004
    @Test func onlyAChangedPriceGetsTodaysDate() throws {
        let later = Day("2027-01-05")!
        var draft = PricesDraft(sample, input: comma), ledger = sample
        #expect(draft.rows.count == 6 && !draft.rows.contains { $0.asset.kind == .cash })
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
        #expect(try draft.debt() == sample.debts[0])
        let status = try #require(draft.status(today: today))
        #expect(status.paid == 4 && status.remainingAmount == 12_000)
        for count in ["0", "601", "2,5", "abc"] {
            draft.count.text = count
            #expect(throws: FieldProblem(.count, .notACount)) { try draft.debt() }
            #expect(draft.status(today: today) == nil)
        }
        draft.count.text = "600"
        #expect(try draft.debt().count == 600)
    }

    /// A due date that has come counts as paid, so a new debt mustn't start with one.
    // covers: FR-DBT-001
    @Test(arguments: [("2026-12-29", "2027-01-29"), ("2027-01-31", "2027-02-28")])
    func aNewDebtStartsNextMonth(opened: String, first: String) throws {
        let day = try #require(Day(opened))
        var draft = DebtDraft(newOn: day, input: comma)
        #expect(draft.firstPayment == Day(first))
        draft.name = "Telefon"
        draft.monthly.text = "2400"
        draft.count.text = "9"
        #expect(draft.status(today: day)?.paid == 0)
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
