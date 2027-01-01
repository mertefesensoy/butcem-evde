import Foundation
import Testing
@testable import MoneyCore

func fixture(_ name: String) throws -> Data {
    let file = try #require(Bundle.module.url(forResource: "Fixtures/\(name)", withExtension: "json"), "no fixture \(name)")
    return try Data(contentsOf: file)
}

struct JSONTests {
    private func read(_ text: String) -> JSONValue? { try? JSONValue(Data(text.utf8)) }

    // covers: FR-NUM-001
    @Test(arguments: ["14.6", "0.0000019", "1e-7", "1E+21", "0.30000000000000004", "1e300", "-0", "12345678901234567890.123456789"])
    func numbersStayText(text: String) {
        #expect(read(text) == .number(text))
        #expect(read("[\(text)]")?.compactText == "[\(text)]")
    }

    @Test func textSurvives() throws {
        #expect(read(#""a\"\\\/\b\f\n\r\tş""#) == .string("a\"\\/\u{8}\u{C}\n\r\tş"))
        #expect(read(#""\u0131\u011F \ud83d\ude00""#) == .string("ığ 😀"))
        // Half an emoji, which the web version's cut can leave behind, stands for nothing.
        #expect(read(#""a\ud83d""#) == .string("a"))
        #expect(read(#""\ud83dx\ude00""#) == .string("x"))
        #expect(read(#""\ud83d\u0041""#) == .string("A"))
        let hard = JSONValue.object(["a\"b": .string("ç\n\t\\\u{1}\u{1F}😀"), "": .array([.null, .bool(true), .bool(false)])])
        #expect(try JSONValue(hard.data) == hard)
        #expect(read(hard.compactText) == hard)
    }

    @Test func structureAndSpace() {
        #expect(read(" { \"a\" : [ ] , \"b\" : { } }\r\n") == .object(["a": .array([]), "b": .object([:])]))
        #expect(read("\u{FEFF}[1]") == .array([.number("1")]))
        #expect(read(#"{"a":1,"a":2}"#) == .object(["a": .number("2")]))
        let written = JSONValue.object(["b": .array([]), "a": .array([.object(["y": .null, "x": .number("1")])])]).data
        #expect(String(decoding: written, as: UTF8.self) == "{\n \"a\":[\n  {\"x\":1,\"y\":null}\n ],\n \"b\":[]\n}\n")
    }

    @Test(arguments: ["", " ", "{", "[1,]", "{\"a\":1,}", "{a:1}", "[1 2]", "01", "1.", ".5", "+1", "-", "1e", "NaN", "Infinity", "-Infinity",
                      "nul", "tru", "\"a", "\"\\x\"", "\"\\u12\"", "\"a\nb\"", "[1]x", "'a'", "[1]]"])
    func whatIsNotJSONIsRefused(text: String) { #expect(read(text) == nil) }

    @Test func deepNestingAndBadBytesDontCrash() {
        #expect(read(String(repeating: "[", count: 100_000)) == nil)
        #expect(read(String(repeating: "[", count: 20) + String(repeating: "]", count: 20)) != nil)
        #expect((try? JSONValue(Data([0x22, 0xFF, 0x22]))) == nil)
        #expect((try? JSONValue(Data())) == nil)
    }
}

struct BackupTests {
    static let sample = Ledger.sample(today: goldenDay)
    private func read(_ text: String) throws -> Backup { try Backup.read(Data(text.utf8), today: goldenDay) }

    // MARK: The contract

    // The expected file was built by a separate script, not by this code, and the web version's code opens
    // it with assets of 269.500: it doesn't know the 15.000 of money in hand.
    // covers: FR-BAK-001
    @Test func theFileIsExactlyThis() throws {
        let written = String(decoding: Backup.write(Self.sample), as: UTF8.self).split(separator: "\n", omittingEmptySubsequences: false)
        let expected = String(decoding: try fixture("sample"), as: UTF8.self).split(separator: "\n", omittingEmptySubsequences: false)
        #expect(written.count == expected.count)
        for (written, expected) in zip(written, expected) where written != expected { #expect(written == expected) }
    }

    // covers: FR-BAK-001
    @Test func whatIsWrittenIsReadBack() throws {
        for ledger in [Self.sample, Ledger(), Ledger.sample(today: day("2028-02-29"), language: .english)] {
            let backup = try Backup.read(Backup.write(ledger), today: day("2030-01-01"))
            #expect(backup.ledger == ledger)
            #expect(backup.repairs == 0)
            #expect(Backup.write(backup.ledger) == Backup.write(ledger))
        }
    }

    // The demo reads the first entry of `ay`, so the main goal must stand there even when it is empty.
    // covers: FR-BAK-001
    @Test func theMainGoalComesFirst() throws {
        var ledger = Ledger()
        ledger.extraGoals = [Goal(id: "x", name: "Tatil", price: 5)]
        let entries = try #require(try JSONValue(Backup.write(ledger)).object?["ay"]?.array)
        #expect(entries.map { $0.object?["id"] } == [.string("genel"), .string("x")])
        #expect(try Backup.read(Backup.write(ledger), today: goldenDay).ledger == ledger)
    }

    // The app's language never reaches the file.
    // covers: FR-BAK-003
    @Test func storedWordsAreTheOldOnes() {
        #expect(TransactionKind.allCases.map(\.rawValue) == ["Gider", "Gelir", "Yatırım", "Yatırım satışı", "Transfer", "Devir"])
        #expect(AssetKind.allCases.map(\.rawValue) == ["Hisse", "Altın", "Fon", "Döviz", "Kripto", "Nakit", "Diğer"])
        #expect(DebtKind.allCases.map(\.rawValue) == ["Kredi kartı", "Kredi", "Diğer"])
        #expect(Currency.allCases.map(\.rawValue) == ["TL", "USD"])
        let english = String(decoding: Backup.write(Ledger.sample(today: goldenDay, language: .english)), as: UTF8.self)
        for word in [#""kat":"Maaş""#, #""tur":"Gelir""#, #""s":"Altın""#] { #expect(english.contains(word)) }
    }

    @Test func thePersonSeesTheAppsName() { #expect(Backup.fileName(today: goldenDay) == "Bütçem Evde yedek 2026-12-29.json") }

    // MARK: Files from the other versions

    // Written by the web version's own code from its sample.
    // covers: FR-BAK-001, FR-SUM-003
    @Test func theWebVersionsBackupGivesTheGoldenNumbers() throws {
        let backup = try Backup.read(fixture("web-sample"), today: goldenDay), ledger = backup.ledger
        #expect(backup.repairs == 0)
        #expect(backup.hasSettings)
        #expect(ledger.recordCount == 138)
        #expect(ledger.netWorth(today: goldenDay).amount == 214_400)
        #expect(ledger.portfolio.value == 188_200)
        #expect(ledger.portfolio.totalReturn == 25_100)
        #expect(ledger.remainingDebt(today: goldenDay) == 70_100)
        #expect(ledger.goalProgress.remaining == 504_700)
        #expect(ledger.thisMonth(today: goldenDay).income == 84_500)
        #expect(ledger.assets[2].price == n("14.6"))
        // It knows no purchase rate, so neither do we.
        #expect(ledger.holding(ledger.assets[4]).missingRate == .purchase)
    }

    // covers: FR-BAK-001, FR-NUM-001
    @Test func theWebVersionsOddValuesSurvive() throws {
        let backup = try Backup.read(fixture("web-edge"), today: goldenDay), ledger = backup.ledger
        #expect(backup.repairs == 0)
        #expect(ledger.transactions[0].id == "lk3x9_a-B")
        #expect(ledger.transactions[0].amount == n("0.30000000000000004"))
        #expect(ledger.transactions[0].category.stored == "Kahve & \"çay\"")
        #expect(ledger.transactions[0].note == "satır\nsonu \\ sekme\t")
        #expect(ledger.assets[0].quantity == n("0.00000019"))
        #expect(ledger.assets[0].price == n("0.0000001"))
        #expect(ledger.assets[0].name == String(repeating: "a", count: 79))
        #expect(ledger.assets[1].averageCost == n("2666.6666666666665"))
        #expect(ledger.debts[0].count == 600)
        // Its first entry isn't the main goal; the id decides.
        #expect(ledger.goal.name == "Örnek ev")
        #expect(ledger.settings.dollarRate == n("41.25"))
        #expect(ledger.extraGoals.map(\.name) == ["Örnek tatil"])
        #expect(try Backup.read(Backup.write(ledger), today: goldenDay).ledger == ledger)
    }

    // Our own sample, opened and written again by the web version: the purchases and the opening amount are gone,
    // nothing else is.
    // covers: FR-BAK-001, FR-AST-003, FR-GOL-004, FR-CSH-003
    @Test func aTripThroughTheWebVersionLosesOnlyWhatItDoesNotKnow() throws {
        let backup = try Backup.read(fixture("sample-through-web"), today: goldenDay)
        #expect(backup.repairs == 0)
        #expect(backup.ledger.assets[4].lots.isEmpty)
        #expect(backup.ledger.assets[4].liraCost == nil)
        #expect(backup.ledger.extraGoals == Self.sample.extraGoals)
        #expect(backup.ledger.transactions == Self.sample.transactions)
        #expect(backup.ledger.settings.openingCash == nil)
        #expect(backup.ledger.netWorth(today: goldenDay).amount == 199_400)
        // Restored on the phone it came from, even these stay.
        let plan = RestorePlan(backup, into: Self.sample)
        #expect(plan.changesNothing)
        #expect(plan.applied(to: Self.sample) == Self.sample)
    }

    // The demo's `testWebYedegi`.
    // covers: FR-BAK-001, FR-BAK-004
    @Test func demo_webYedegi() throws {
        let text = #"{"surum":1,"tx":[{"id":"a","d":"2026-12-01","tur":"Gelir","kat":"Maaş","not":"","a":10},{"id":"b","d":"x","tur":"?","a":null}],"as":[{"id":"c","k":"X","s":"Kripto","cur":"USD","q":2,"o":1,"f":3,"t":0,"h":false,"pd":""}],"de":[{"id":"d","k":"T","o":"Kredi kartı","n":1e9,"a":5,"d":"2026-12-01"}],"ay":[{"id":"genel","usd":40,"vh":0,"hk":"","hf":0,"hm":0,"ha":0}]}"#
        let backup = try read(text), ledger = backup.ledger
        #expect(ledger.transactions[0].amount == 10)
        #expect(ledger.transactions[1].category.stored == "Diğer")
        #expect(ledger.allHoldings.value == 240)
        #expect(ledger.debts[0].count == 600)
        #expect(throws: BackupProblem.notABackup) { try read("{}") }
        #expect(try Backup.read(Backup.write(ledger), today: goldenDay).ledger == ledger)
        // The second transaction's day, kind, category and amount, and the debt's count.
        #expect(backup.repairs == 5)
        #expect(ledger.transactions[1].day == goldenDay)
        #expect(ledger.transactions[1].kind == .spending)
    }

    // MARK: Refused

    // covers: FR-BAK-001
    @Test func onlyVersionOneIsOpened() {
        #expect(throws: BackupProblem.unknownVersion) { try read(#"{"surum":2,"tx":[]}"#) }
        #expect(throws: BackupProblem.unknownVersion) { try read(#"{"surum":0,"tx":[]}"#) }
        #expect(throws: BackupProblem.notABackup) { try read(#"{"surum":"1","tx":[]}"#) }
        #expect(throws: BackupProblem.notABackup) { try read(#"{"surum":true}"#) }
        #expect(throws: BackupProblem.notABackup) { try read(#"{"tx":[]}"#) }
        #expect(throws: BackupProblem.notABackup) { try read("[1]") }
        #expect(throws: BackupProblem.notABackup) { try read("bozuk") }
        #expect(throws: BackupProblem.notABackup) { try read(#"{"surum":1,"tx":[{"a":NaN}]}"#) }
        #expect((try? read(#"{"surum":1.0}"#))?.ledger == Ledger())
        #expect((try? read(#"{"surum":1}"#))?.hasSettings == false)
    }

    // MARK: Repairs

    private func transaction(_ fields: String) throws -> (LedgerTransaction?, Int) {
        let backup = try read(#"{"surum":1,"tx":[{"id":"a","d":"2026-12-01","tur":"Gelir","kat":"Maaş","not":"","a":10"# + fields + "}]}")
        return (backup.ledger.transactions.first, backup.repairs)
    }

    // covers: FR-BAK-004, FR-NUM-001
    @Test(arguments: [
        (#""12.5""#, "12.5", 0), (#"" 7 ""#, "7", 0), ("-3", "-3", 0), ("1e-7", "0.0000001", 0), (#""1e-7""#, "0.0000001", 0),
        (#""abc""#, "0", 1), (#""""#, "0", 1), ("null", "0", 1), ("true", "0", 1), ("[1]", "0", 1), ("1e300", "0", 1), (#""NaN""#, "0", 1),
        ("1e18", "0", 1), ("999999999999999999", "999999999999999999", 0),
    ])
    func amounts(json: String, expected: String, repairs: Int) throws {
        let (record, count) = try transaction(#","a":"# + json)
        #expect(record?.amount == n(expected))
        #expect(count == repairs)
    }

    // covers: FR-BAK-004
    @Test func damagedFieldsFallBack() throws {
        #expect(try transaction(#","d":"2026-02-30""#).0?.day == goldenDay)
        #expect(try transaction(#","d":"2026-02-30""#).1 == 1)
        #expect(try transaction(#","tur":"Income""#).0?.kind == .spending)
        #expect(try transaction(#","tur":"Income""#).1 == 1)
        #expect(try transaction(#","kat":"""#).0?.category.builtIn == .other)
        #expect(try transaction(#","kat":5"#).0?.category.stored == "5")
        #expect(try transaction(#","not":null"#).1 == 0)
        #expect(try transaction(#","not":{}"#).1 == 1)
        let long = String(repeating: "ş", count: 121)
        #expect(try transaction(#","not":"\#(long)""#).0?.note.count == 120)
        #expect(try transaction(#","not":"\#(long)""#).1 == 1)
        #expect(try transaction(#","unknown":1"#).1 == 0)
    }

    // covers: FR-BAK-004
    @Test func damagedAssetsAndDebts() throws {
        let backup = try read(#"{"surum":1,"as":[{"id":"a"},7,{"id":"b","k":"B","s":"Hisse","cur":"EUR","q":1,"o":2,"f":3,"h":1,"pd":"x"}],"de":[{"id":"c","n":0.4},{"id":"d","k":"D","o":"Kredi","n":2.5,"a":1,"d":"2026-01-01"}],"tx":{}}"#)
        let ledger = backup.ledger
        #expect(ledger.assets.map(\.name) == ["Varlık", "B"])
        #expect(ledger.assets[0].kind == .other && ledger.assets[0].currency == .lira && ledger.assets[0].quantity == 0)
        #expect(ledger.assets[1].currency == .lira && !ledger.assets[1].inGoalAccount && ledger.assets[1].priceDay == nil)
        #expect(ledger.debts.map(\.name) == ["Borç", "D"])
        #expect(ledger.debts.map(\.count) == [1, 3])
        // a: name, kind, currency, quantity, cost, price. 7: one record. b: currency, account, price day.
        // c: name, kind, count, amount, day. d: count. tx: one list.
        #expect(backup.repairs == 6 + 1 + 3 + 5 + 1 + 1)
    }

    // Nothing may be lost to an id, and opening a file twice must not add it twice.
    // covers: FR-BAK-004
    @Test func idsAreRepairedTheSameWayEveryTime() throws {
        let text = #"{"surum":1,"tx":[{"id":"a","d":"2026-12-01","tur":"Gelir","kat":"K","a":1},{"id":"a","d":"2026-12-01","tur":"Gelir","kat":"K","a":2},{"id":"a","d":"2026-12-01","tur":"Gelir","kat":"K","a":1},{"id":"a b","d":"2026-12-01","tur":"Gelir","kat":"K","a":3},{"d":"2026-12-01","tur":"Gelir","kat":"K","a":4},{"id":"","d":"2026-12-01","tur":"Gelir","kat":"K","a":5}]}"#
        let first = try read(text)
        #expect(first.ledger.transactions.map(\.amount) == [1, 2, 3, 4, 5])
        #expect(first.ledger.transactions[1].id == "a-2")
        #expect(Set(first.ledger.transactions.map(\.id)).count == 5)
        #expect(first.repairs == 5)
        #expect(try read(text) == first)
        let once = RestorePlan(first, into: Ledger()).applied(to: Ledger())
        #expect(RestorePlan(try read(text), into: once).changesNothing)
    }

    // The demo writes "genel" for every entry of `ay`.
    // covers: FR-BAK-004
    @Test func aFurtherGoalThatLostItsIdIsKept() throws {
        let ledger = try read(#"{"surum":1,"ay":[{"id":"genel","usd":40,"hk":"Araç","hf":5},{"id":"genel","hk":"Tatil","hf":3},{"id":"genel"}]}"#).ledger
        #expect(ledger.goal.name == "Araç")
        #expect(ledger.settings.dollarRate == 40)
        #expect(ledger.extraGoals.map(\.name) == ["Tatil"])
        #expect(ledger.extraGoals[0].id != Goal.mainID)
    }

    // covers: FR-AST-002, FR-AST-003, FR-BAK-004
    @Test func lotsThatNoLongerFitMakeTheRateUnknown() throws {
        func asset(_ q: String, lots: String) throws -> (Asset, Int) {
            let backup = try read(#"{"surum":1,"as":[{"id":"a","k":"A","s":"Hisse","cur":"USD","q":\#(q),"o":100,"f":1,"t":0,"h":false,"pd":"","lots":\#(lots)}]}"#)
            return (backup.ledger.assets[0], backup.repairs)
        }
        let good = try asset("10", lots: #"[{"d":"2026-01-01","q":4,"o":100,"usd":30},{"q":6,"o":100,"usd":35}]"#)
        #expect(good.0.liraCost == 33_000 && good.1 == 0)
        #expect(good.0.lots[1].day == nil)
        let edited = try asset("11", lots: #"[{"q":10,"o":100,"usd":30}]"#)
        #expect(edited.0.liraCost == nil && edited.0.quantity == 11 && edited.1 == 1)
        let withoutRate = try asset("10", lots: #"[{"d":"2026-01-01","q":10,"o":100}]"#)
        #expect(withoutRate.0.liraCost == nil && withoutRate.0.lots.count == 1 && withoutRate.1 == 0)
        #expect(try asset("10", lots: "7").1 == 1)
        #expect(try asset("10", lots: "[]").1 == 0)
    }

    // MARK: Restoring

    // covers: FR-BAK-002
    @Test func thePlanTellsWhatWouldHappen() throws {
        var mine = Self.sample, theirs = Ledger()
        mine.settings.dollarRate = 45
        theirs.transactions = [Self.sample.transactions[0], LedgerTransaction(id: "new", day: goldenDay, amount: 7)]
        var changed = Self.sample.transactions[1]
        changed.amount += 1
        theirs.transactions.append(changed)
        theirs.debts = [Self.sample.debts[0]]
        theirs.settings = Self.sample.settings
        theirs.goal = Goal(id: Goal.mainID, name: "Ev", price: 900_000, monthlySaving: 12_000, saved: 350_000)
        theirs.extraGoals = [Goal(id: "g", name: "Tatil", price: 5)]

        var plan = RestorePlan(try Backup.read(Backup.write(theirs), today: goldenDay), into: mine)
        #expect(plan.transactions.added.map(\.id) == ["new"])
        #expect(plan.transactions.replaced.map(\.old) == [Self.sample.transactions[1]])
        #expect(plan.transactions.replaced.map(\.new) == [changed])
        #expect(plan.transactions.unchanged == 1)
        #expect(plan.debts.isEmpty && plan.debts.unchanged == 1)
        #expect(plan.assets.isEmpty && plan.assets.unchanged == 0)
        #expect(plan.goals.added.map(\.name) == ["Tatil"])
        #expect(plan.settings == [.dollarRate(old: 45, new: 40), .goalName(old: "Örnek araç", new: "Ev")])
        #expect(plan.repairs == 0 && !plan.changesNothing)

        let restored = plan.applied(to: mine)
        #expect(restored.transactions.count == mine.transactions.count + 1)
        #expect(restored.transactions[1] == changed, "a replaced record keeps its place")
        #expect(restored.assets == mine.assets, "nothing is deleted")
        #expect(restored.settings.dollarRate == 40 && restored.goal.name == "Ev")

        plan.includesSettings = false
        let kept = plan.applied(to: mine)
        #expect(kept.settings == mine.settings && kept.goal == mine.goal)
        #expect(kept.transactions == restored.transactions && kept.extraGoals == restored.extraGoals)
        #expect(plan.settings.count == 2, "what is left out can still be shown")
    }

    // The demo's fifth defect: a file without a figure replaced the one that had been entered.
    // covers: FR-BAK-002
    @Test func whatTheFileDoesntSayErasesNothing() throws {
        let blank = try read(#"{"surum":1,"ay":[{"id":"genel","usd":0,"vh":0,"hk":"","hf":0,"hm":0,"ha":0}]}"#)
        #expect(RestorePlan(blank, into: Self.sample).changesNothing)
        #expect(RestorePlan(blank, into: Self.sample).applied(to: Self.sample) == Self.sample)
        #expect(RestorePlan(try read(#"{"surum":1}"#), into: Self.sample).settings.isEmpty)
        // A goal is taken as a whole, so its old price doesn't end up under the new name.
        let goal = RestorePlan(try read(#"{"surum":1,"ay":[{"id":"genel","hk":"Ev"}]}"#), into: Self.sample)
        #expect(goal.settings.contains(.goalPrice(old: 900_000, new: 0)))
        #expect(goal.applied(to: Self.sample).goal == Goal(id: Goal.mainID, name: "Ev"))
        #expect(goal.applied(to: Self.sample).settings == Self.sample.settings)
    }

    // covers: FR-BAK-002
    @Test func restoringOnANewPhoneGivesTheSameLedger() throws {
        let plan = RestorePlan(try Backup.read(Backup.write(Self.sample), today: goldenDay), into: Ledger())
        #expect(plan.transactions.added.count == 128 && plan.assets.added.count == 6 && plan.debts.added.count == 3)
        #expect(plan.applied(to: Ledger()) == Self.sample)
    }

    // A new record ends one year ahead. What is in a file exists already, whatever day it has.
    // covers: FR-CAL-003, FR-BAK-001
    @Test func aFileMayHoldAnyDay() throws {
        let far = day("2062-12-29")
        var ledger = Ledger()
        ledger.transactions = [LedgerTransaction(id: "t", day: far, amount: 1), LedgerTransaction(id: "u", day: day("2027-12-30"), amount: 2)]
        ledger.assets = [Asset(id: "a", name: "A", kind: .stock, currency: .dollar, quantity: 2, averageCost: 3,
                               lots: [Lot(day: far, quantity: 2, unitPrice: 3, rate: 40)], price: 4, priceDay: far)]
        ledger.debts = [Debt(id: "d", name: "D", count: 3, monthly: 5, firstPayment: far)]
        for isLedgerFile in [false, true] {
            let read = try Backup.read(Backup.write(ledger), today: goldenDay, isLedgerFile: isLedgerFile)
            #expect(read.ledger == ledger && read.repairs == 0)
            #expect(RestorePlan(read, into: Ledger()).applied(to: Ledger()) == ledger)
        }
    }

    // Between the preview and "restore" a record may have been added.
    // covers: FR-BAK-002
    @Test func applyingUsesTheLedgerAsItIsThen() throws {
        let plan = RestorePlan(try Backup.read(Backup.write(Self.sample), today: goldenDay), into: Ledger())
        var later = Ledger()
        later.put(LedgerTransaction(id: "late", day: goldenDay, amount: 1))
        #expect(plan.applied(to: later).transactions.first?.id == "late")
        #expect(plan.applied(to: later).transactions.count == 129)
    }
}
