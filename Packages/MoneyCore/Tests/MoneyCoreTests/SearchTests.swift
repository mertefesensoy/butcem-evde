import Foundation
import Testing
@testable import MoneyCore

@Suite("Searching the records (FR-TRX-007)")
struct SearchTests {
    private let sample = Ledger.sample(today: goldenDay)

    private func search(_ text: String, in ledger: Ledger? = nil) -> [LedgerTransaction] {
        (ledger ?? sample).transactions(matching: text, language: .turkish) { $0.stored }
    }

    @Test func aCategoryIsFoundInEveryMonthTheNewestFirst() {
        let found = search("market")
        #expect(found.count == 16)
        #expect(found.first?.day == day("2026-12-05"))
        #expect(found.first?.amount == 11_700)
        #expect(found.map(\.day) == found.map(\.day).sorted(by: >))
        #expect(found.allSatisfy { $0.category == TransactionCategory(.groceries) })
    }

    @Test func everyWordHasToFit() {
        #expect(search("market kasım").map(\.amount) == [12_672, 10_296])
        #expect(search("kasım 2025 market").map(\.amount) == [10_296])
        #expect(search("market zzz").isEmpty)
    }

    @Test(arguments: ["11.700", "11700", "11.7", "11700,00", "11.700,00 TL", "11.700 lira"])
    func anAmountIsFoundByItsBeginning(_ typed: String) {
        #expect(search(typed).contains { $0.amount == 11_700 })
    }

    /// 700 is the electricity of September 2025. 11.700 has it inside, and isn't meant.
    @Test func anAmountIsNotFoundByItsEnd() {
        #expect(search("700").map(\.amount) == [700])
    }

    @Test func aDayAndAYearAreFound() {
        #expect(search("15").contains { $0.day == day("2026-12-15") })
        #expect(search("2025").allSatisfy { $0.day.year == 2025 })
        #expect(search("2025").count == 32)
    }

    @Test(arguments: ["soğan", "SOĞAN", "sogan", "İncir", "incir", "INCIR", "ıncır", "pazar i"])
    func capitalsAccentsAndTheTwoKindsOfIMakeNoDifference(_ typed: String) {
        var ledger = Ledger()
        ledger.transactions = [LedgerTransaction(day: goldenDay, note: "Pazar: soğan, İNCİR ve kırmızı biber", amount: 250),
                               LedgerTransaction(day: goldenDay, note: "Ekmek", amount: 20)]
        #expect(search(typed, in: ledger).map(\.amount) == [250])
    }

    /// The person's own words, and the app's name for a built-in one.
    @Test func theNameOnTheScreenCounts() {
        var ledger = Ledger()
        ledger.transactions = [LedgerTransaction(day: goldenDay, category: TransactionCategory(.rent), amount: 1),
                               LedgerTransaction(day: goldenDay, category: TransactionCategory(stored: "Balık yemi"), amount: 2)]
        let names = { (category: TransactionCategory) in category.builtIn == .rent ? "Ev" : category.stored }
        #expect(ledger.transactions(matching: "ev", language: .turkish, label: names).map(\.amount) == [1])
        #expect(ledger.transactions(matching: "kira", language: .turkish, label: names).isEmpty)
        #expect(ledger.transactions(matching: "balik", language: .turkish, label: names).map(\.amount) == [2])
    }

    @Test(arguments: ["", "   ", "\n"])
    func anEmptySearchFindsNothing(_ typed: String) { #expect(search(typed).isEmpty) }

    @Test func ofTwoOnOneDayTheLaterOneComesFirst() {
        var ledger = Ledger()
        ledger.transactions = [1, 2, 3].map { LedgerTransaction(day: goldenDay, note: "çay", amount: $0) }
        #expect(search("çay", in: ledger).map(\.amount) == [3, 2, 1])
    }

    /// Two words find exactly what both find alone, in any ledger.
    @Test func moreWordsOnlyNarrowItDown() {
        var dice = Dice(27)
        for _ in 0..<100 {
            let ledger = Ledger.random(&dice, today: goldenDay)
            for (one, other) in [("a", "2026"), ("1", "e"), ("mart", "k")] {
                let both = Set(search(one, in: ledger).map(\.id)).intersection(search(other, in: ledger).map(\.id))
                #expect(Set(search("\(one) \(other)", in: ledger).map(\.id)) == both)
            }
        }
    }
}
