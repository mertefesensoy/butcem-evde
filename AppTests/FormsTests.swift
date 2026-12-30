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
