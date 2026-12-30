import Foundation
import Testing
@testable import MoneyCore

// Defects found by attacking the core on 2026-12-30. Each test failed before its fix.
struct AttackDefectTests {
    private func read(_ text: String) throws -> Backup { try Backup.read(Data(text.utf8), today: goldenDay) }

    // The widget file holds products and sums, which may pass 10^18 although no typed number may. It was
    // written and could never be read again, so the widget said "open the app" for good (ADR-0017).
    // covers: FR-STO-002, FR-WID-001
    @Test func aLargeFigureDoesNotMakeTheWidgetFileUnreadable() {
        var rich = Ledger()
        rich.assets = [Asset(id: "a", name: "A", kind: .stock, currency: .lira, quantity: n("100000000000000000"), averageCost: 1, price: 10, priceDay: nil)]
        let owned = WidgetSnapshot(rich, today: goldenDay)
        #expect(WidgetSnapshot(data: owned.data) == owned)
        // A goal of one kuruş, with more saved than it needs.
        var small = Ledger()
        small.goal = Goal(price: n("0.01"), saved: n("100000000000000000"))
        let ratio = WidgetSnapshot(small, today: goldenDay)
        #expect(WidgetSnapshot(data: ratio.data) == ratio)
    }

    // ADR-0014: "a smaller quantity shrinks every lot by the same share". The last lot took the rounding of
    // all the others; a tiny last lot went below zero, all lots were dropped, and the app then said
    // "kur bilgisi yok" about a rate that the person had typed.
    // covers: FR-AST-002, FR-AST-003, FR-AST-004
    @Test func sellingKeepsTheRatesWhenTheLastPurchaseWasTiny() {
        var edit = AssetEdit()
        edit.kind = .crypto
        edit.currency = .dollar
        edit.quantity = 1_000_000_000
        edit.averageCost = n("0.00001")
        edit.purchaseRate = 30
        let asset = Asset(edit, id: "a", today: goldenDay).adding(Lot(day: goldenDay, quantity: n("0.0000001"), unitPrice: n("0.00001"), rate: 40))
        #expect(asset.lots.count == 2)
        var sale = AssetEdit(asset)
        sale.quantity = n("666666666.6666666")
        let left = asset.applying(sale, today: goldenDay)
        #expect(left.lots.count == 2)
        #expect(left.lots.sum(\.quantity) == left.quantity)
        #expect(left.lots.allSatisfy { $0.quantity > 0 })
        #expect(left.liraCost?.rounded(2) == 200_000)
    }

    // `isDollarRateMissing` says that the totals leave dollar assets out. With a rate below zero they
    // were counted as a negative value instead, and net worth fell by it.
    // covers: FR-AST-001, FR-SUM-001
    @Test func aRateBelowZeroIsAMissingRate() throws {
        var ledger = try read(#"{"surum":1,"as":[{"id":"a","k":"A","s":"Hisse","cur":"USD","q":10,"o":1,"f":100,"t":5,"h":false,"pd":""},{"id":"b","k":"B","s":"Nakit","cur":"TL","q":500,"o":1,"f":1,"t":0,"h":false,"pd":""}],"ay":[{"id":"genel","usd":0}]}"#).ledger
        ledger.settings.dollarRate = -40
        #expect(ledger.isDollarRateMissing)
        #expect(ledger.netWorth(today: goldenDay).amount == 500)
        #expect(ledger.portfolio.value == 0)
        #expect(ledger.holding(ledger.assets[0]).dividends == 0)
        #expect(WidgetSnapshot(ledger, today: goldenDay).netWorth(on: goldenDay) == 500)
    }

    // A purchase's damaged day and rate became "unknown" without being counted. For our own file that also
    // meant that no copy of the original was kept before the next save (ADR-0016).
    // covers: FR-BAK-004, FR-STO-001
    @Test(arguments: [(#""d":"2026-02-30","usd":30"#, 1), (#""d":7,"usd":30"#, 1), (#""d":"2026-02-28","usd":-30"#, 1), (#""d":"x","usd":-1"#, 2),
                      (#""usd":30"#, 0), (#""d":"2026-02-28","usd":30"#, 0), (#""d":"2026-02-28""#, 0)])
    func aPurchasesDamagedFieldsAreCounted(fields: String, repairs: Int) throws {
        let backup = try read(#"{"surum":1,"as":[{"id":"a","k":"A","s":"Hisse","cur":"USD","q":13,"o":100,"f":1,"t":0,"h":false,"pd":"","lots":[{"q":10,"o":100,\#(fields)},{"d":"2026-01-01","q":3,"o":100,"usd":30}]}]}"#)
        #expect(backup.repairs == repairs)
        #expect(backup.ledger.assets[0].lots.count == 2)
    }

    // "Typing the label of a built-in category picks that category." With plain lower case, İ and I never
    // matched i and ı, so one category became two and each showed a part of the spending.
    // covers: FR-TRX-005, FR-BAK-003
    @Test(arguments: [("internet ve tv", BuiltInCategory.internet), ("İNTERNET VE TV", .internet), ("KİRA", .rent), ("kira", .rent),
                      ("ULAŞIM VE ARAÇ", .transport), ("ulaşım ve araç", .transport), ("TATİL VE EĞLENCE", .leisure), ("SAĞLIK", .health)])
    func turkishCapitalsLeadToTheSameCategory(typed: String, expected: BuiltInCategory) {
        #expect(TransactionCategory(typed: typed, for: .spending, label: \.rawValue) == TransactionCategory(expected))
    }
    @Test func onlyTheWholeLabelLeadsToACategory() {
        #expect(TransactionCategory(typed: "ALTIN ALIMI", for: .investment, label: \.rawValue).builtIn == .goldPurchase)
        #expect(TransactionCategory(typed: "Kır", for: .spending, label: \.rawValue).stored == "Kır")
    }

    // ADR-0015: "Two different records with one id are both kept", and the same one twice counts once.
    // covers: FR-BAK-004
    @Test func recordsThatShareAnIdAreNeitherLostNorDoubled() throws {
        func amounts(_ records: [(String, Int)]) throws -> [Decimal] {
            let list = records.map { #"{"id":"\#($0.0)","d":"2026-12-01","tur":"Gider","kat":"K","not":"","a":\#($0.1)}"# }
            let joined = list.joined(separator: ",")
            let text = #"{"surum":1,"tx":[\#(joined)]}"#
            let backup = try read(text)
            #expect(Set(backup.ledger.transactions.map(\.id)).count == backup.ledger.transactions.count)
            #expect(RestorePlan(try read(text), into: RestorePlan(backup, into: Ledger()).applied(to: Ledger())).changesNothing)
            return backup.ledger.transactions.map(\.amount)
        }
        // The second one appears twice: it was added twice.
        #expect(try amounts([("a", 1), ("a", 2), ("a", 2)]) == [1, 2])
        // The new id of the second one was already somebody's: that record was dropped.
        #expect(try amounts([("a", 1), ("a", 2), ("a-2", 2)]) == [1, 2, 2])
    }

    // Two coffees on one day, in a file without ids. The demo and the web version give each its own id and
    // keep both (`kimlik` in `Modeller.swift`, `uid()` in `index.html`); one of ours was lost.
    // covers: FR-BAK-001, FR-BAK-004
    @Test func twoEqualRecordsWithoutAnIdAreBothKept() throws {
        let one = #"{"d":"2026-12-01","tur":"Gider","kat":"Kahve","not":"","a":50}"#
        let text = #"{"surum":1,"tx":[\#(one),\#(one),\#(one)]}"#
        let backup = try read(text)
        #expect(backup.ledger.transactions.map(\.amount) == [50, 50, 50])
        // Opening the file twice still adds nothing.
        #expect(RestorePlan(try read(text), into: RestorePlan(backup, into: Ledger()).applied(to: Ledger())).changesNothing)
    }

    // Finding a free id began at 2 every time, so the time grew with the square of the records: four seconds
    // for 4,000 with one id, on a computer, and the app stands still while it opens a file.
    // covers: FR-BAK-004
    @Test func thousandsOfRecordsWithOneIdOpenQuickly() throws {
        let list = (1...10_000).map { #"{"id":"a","d":"2026-12-01","tur":"Gider","kat":"K","not":"","a":\#($0)}"# }
        let joined = list.joined(separator: ",")
        let clock = ContinuousClock(), start = clock.now
        let ledger = try read(#"{"surum":1,"tx":[\#(joined)]}"#).ledger
        #expect(ledger.transactions.count == 10_000)
        #expect(clock.now - start < .seconds(6))
    }

    // `Loaded.repairs`: "The file as it was is kept before the next save." After an erase that failed on a
    // full disk the store had forgotten that, and the next save destroyed the original.
    // covers: FR-STO-001, FR-BAK-004
    @Test func aFailedEraseDoesNotForgetTheOriginal() throws {
        let files = MemoryFiles(), folder = URL(fileURLWithPath: "/ledger", isDirectory: true)
        let store = LedgerStore(folder: folder, files: files)
        let original = Data(#"{"surum":1,"tx":[{"id":"a","d":"2026-12-01","tur":"Gelir","kat":"K","a":"12,5"}],"as":[],"de":[],"ay":[]}"#.utf8)
        files.contents[store.file] = original
        let loaded = try store.load(today: goldenDay)
        #expect(loaded.repairs == 1)
        files.writeError = CocoaError(.fileWriteOutOfSpace)
        #expect(throws: StorageProblem.full) { try store.eraseEverything() }
        #expect(files.contents[store.file] == original)
        files.writeError = nil
        try store.save(loaded.ledger)
        #expect(files.contents[folder.appendingPathComponent("ledger-before-repair.json", isDirectory: false)] == original)
    }

    // No app can enter a rate below zero, so in a file it is damage: counted, and "a setting that was never
    // entered in the file doesn't erase the one here" (ADR-0015). It replaced a good rate, and every dollar
    // asset lost its value.
    // covers: FR-BAK-002, FR-BAK-004
    @Test func aDamagedRateDoesNotReplaceAGoodOne() throws {
        let backup = try read(#"{"surum":1,"ay":[{"id":"genel","usd":-40,"vh":-1}]}"#), sample = Ledger.sample(today: goldenDay)
        #expect(backup.repairs == 2)
        #expect(backup.ledger.settings == LedgerSettings())
        #expect(RestorePlan(backup, into: sample).changesNothing)
        #expect(RestorePlan(backup, into: sample).applied(to: sample).netWorth(today: goldenDay).amount == 214_400)
    }

    // "10^18 or more" is too large (`NumberInput.Problem`). A number just below it, with more digits than a
    // `Decimal` holds, was rounded up to 10^18, saved, and read back from the file as zero.
    // covers: FR-NUM-001
    @Test func aNumberThatRoundsUpToTheLimitIsTooLarge() {
        let nines = String(repeating: "9", count: 18)
        #expect(Decimal(exact: nines + "." + String(repeating: "9", count: 21)) == nil)
        #expect(NumberInput(separator: ",").read(nines + "," + String(repeating: "9", count: 21)) == .failure(.tooLarge))
        #expect(Decimal(exact: nines + "." + String(repeating: "9", count: 20))?.exactText == nines + "." + String(repeating: "9", count: 20))
        #expect(Decimal(exact: "0." + String(repeating: "9", count: 50)) == 1)
    }
}
