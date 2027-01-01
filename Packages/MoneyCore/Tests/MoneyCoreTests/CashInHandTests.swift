import Foundation
import Testing
@testable import MoneyCore

extension Ledger {
    /// The sample as it was before there was money in hand, from a file without the key: the demo's own data.
    static func beforeCash() throws -> Ledger { try Backup.read(fixture("sample-before-cash"), today: goldenDay).ledger }
}

/// "Eldeki para" (ADR-0019). `goldenDay` is today in all of them.
struct CashInHandTests {
    private let today = goldenDay
    private func record(_ id: String, _ kind: TransactionKind, _ amount: Decimal, on day: Day = goldenDay) -> LedgerTransaction {
        LedgerTransaction(id: id, day: day, kind: kind, amount: amount)
    }
    private func stock(_ value: Decimal) -> Asset {
        Asset(id: "stock", name: "Hisse", kind: .stock, currency: .lira, quantity: 1, averageCost: value, price: value, priceDay: nil)
    }

    /// What the owner found while testing: 203.000 came in and net worth said 3.200.
    private var example: Ledger {
        var ledger = Ledger()
        ledger.transactions = [record("i", .income, 203_000), record("s", .spending, 5_000), record("v", .investment, 100_000)]
        ledger.assets = [stock(3_200)]
        return ledger
    }

    // MARK: The rule

    // covers: FR-CSH-001, FR-SUM-001, FR-LAK-002
    @Test func theOwnersExample() {
        let net = example.netWorth(today: today)
        #expect(example.cashInHand(today: today) == 98_000)
        #expect(net.cash == 98_000 && net.assets == 3_200 && net.debt == 0)
        #expect(net.amount == 101_200)
        #expect(net.owned == 101_200 && net.owed == 0 && net.lake == .water(WaterLevel(ratio: 1)))
    }

    // covers: FR-CSH-001, FR-TRX-002
    @Test func whichKindsChangeIt() {
        let changes: [(TransactionKind, Decimal)] = [(.income, 10), (.sale, 10), (.spending, -10), (.investment, -10), (.transfer, 0), (.carryOver, 0)]
        for (kind, change) in changes {
            var ledger = example
            ledger.put(record("new", kind, 10))
            #expect(ledger.cashInHand(today: today) == 98_000 + change, "\(kind)")
            #expect(ledger.netWorth(today: today).amount == 101_200 + change, "\(kind)")
        }
    }

    // covers: FR-CSH-001
    @Test func editingDeletingAndUndoingStayRight() throws {
        var ledger = example
        ledger.put(record("i", .income, 200_000))
        #expect(ledger.cashInHand(today: today) == 95_000)
        ledger.put(record("i", .transfer, 200_000))
        #expect(ledger.cashInHand(today: today) == -105_000)
        ledger = example
        let deleted = ledger.deleteTransaction("s"), deletion = try #require(deleted)
        #expect(ledger.cashInHand(today: today) == 103_000 && ledger.netWorth(today: today).amount == 106_200)
        ledger.undo(deletion)
        #expect(ledger == example && ledger.cashInHand(today: today) == 98_000)
        ledger.deleteAsset("stock")
        #expect(ledger.cashInHand(today: today) == 98_000 && ledger.netWorth(today: today).amount == 98_000)
    }

    // covers: FR-CSH-001
    @Test func aRecordCountsFromItsDayOn() {
        var ledger = example
        ledger.put(record("rent", .spending, 1_000, on: today.adding(days: 1)))
        ledger.put(record("pay", .income, 7_000, on: today.adding(days: 3)))
        let figures: [Int: Decimal] = [-1: 0, 0: 98_000, 1: 97_000, 2: 97_000, 3: 104_000, 400: 104_000]
        for (offset, figure) in figures { #expect(ledger.cashInHand(today: today.adding(days: offset)) == figure, "day \(offset)") }
    }

    // covers: FR-CSH-001
    @Test func aSaleBringsTheMoneyBack() {
        var ledger = example
        ledger.deleteAsset("stock")
        ledger.put(record("sale", .sale, 3_200))
        #expect(ledger.cashInHand(today: today) == 101_200 && ledger.netWorth(today: today).amount == 101_200)
    }

    // covers: FR-CSH-001, FR-GOL-003, FR-GOL-005
    @Test func moneyForTheGoalOnlyMoves() {
        var ledger = example
        ledger.addToGoal(amount: 20_000, today: today)
        #expect(ledger.cashInHand(today: today) == 78_000)
        #expect(ledger.goalAccount.value == 20_000)
        #expect(ledger.netWorth(today: today).amount == 101_200)
        ledger.addToGoal(amount: n("0.5"), today: today)
        #expect(ledger.cashInHand(today: today) == n("77999.5") && ledger.netWorth(today: today).amount == 101_200)
        ledger = example
        // A further goal isn't part of net worth, so nothing leaves.
        ledger.extraGoals = [Goal(id: "trip", name: "Tatil", price: 60_000)]
        ledger.addToGoal("trip", amount: 5_000, today: today)
        #expect(ledger.extraGoals[0].saved == 5_000)
        #expect(ledger.cashInHand(today: today) == 98_000 && ledger.netWorth(today: today).amount == 101_200)
        ledger.addToGoal(amount: 0, today: today)
        ledger.addToGoal(amount: -5, today: today)
        #expect(ledger.cashInHand(today: today) == 98_000)
    }

    /// Long after "Geri al" is gone, the money put aside can still come back.
    // covers: FR-CSH-006, FR-STO-004
    @Test func goalMoneyGoesBackToTheHand() throws {
        var ledger = example
        ledger.addToGoal(amount: 20_000, today: today)
        ledger.put(record("bread", .spending, 100))
        let before = ledger, found = ledger.assets.first(where: \.isGoalCash), birikim = try #require(found)
        #expect(birikim.name == "Birikim" && before.goalCash == 20_000)
        let taken = ledger.deleteAssetReturningMoney(birikim.id), deletion = try #require(taken)
        #expect(ledger.cashInHand(today: today) == 97_900 && ledger.goalCash == 0 && ledger.netWorth(today: today).amount == 101_100)
        ledger.undo(deletion)
        #expect(ledger == before, "and the undo takes it out of the hand again")
        // The other choice: the money is gone, and so is its part of net worth.
        ledger.deleteAsset(birikim.id)
        #expect(ledger.cashInHand(today: today) == 77_900 && ledger.netWorth(today: today).amount == 81_100)
        // Nobody knows where the money of another asset went.
        ledger = before
        ledger.deleteAssetReturningMoney("stock")
        #expect(ledger.cashInHand(today: today) == 77_900 && ledger.goalCash == 20_000)
        // While money in hand hasn't been started there is nothing it could go back to.
        ledger = before
        ledger.settings.openingCash = nil
        let nothing = ledger.deleteAssetReturningMoney(birikim.id)
        #expect(nothing == .asset(birikim, at: 1) && ledger.settings.openingCash == nil)
        // A backup brought the asset back and took its money from the hand. Undoing the deletion then must not do it twice.
        ledger = before
        let again = ledger.deleteAssetReturningMoney(birikim.id)
        ledger = RestorePlan(try Backup.read(Backup.write(before), today: today), into: ledger).applied(to: ledger)
        #expect(ledger.cashInHand(today: today) == 77_900)
        ledger.undo(try #require(again))
        #expect(ledger.cashInHand(today: today) == 77_900 && ledger.netWorth(today: today).amount == 101_100)
    }

    // MARK: The answer

    // covers: FR-CSH-002
    @Test func theFigureIsWhatThePersonSaid() {
        for answer in [0, 1, n("12345.67"), 98_000, 5_000_000] as [Decimal] {
            var ledger = example
            ledger.put(record("later", .income, 400, on: today.adding(days: 5)))
            ledger.setCashInHand(answer, today: today)
            #expect(ledger.cashInHand(today: today) == answer)
            #expect(ledger.cashInHand(today: today.adding(days: 5)) == answer + 400, "what comes later still comes")
            ledger.put(record("bread", .spending, 1))
            #expect(ledger.cashInHand(today: today) == answer - 1)
        }
    }

    // covers: FR-CSH-002
    @Test func aNewLedgerStartsAtZero() {
        #expect(Ledger().cashInHand(today: today) == 0 && Ledger().isEmpty)
        var ledger = Ledger()
        ledger.put(record("i", .income, 50))
        #expect(ledger.cashInHand(today: today) == 50 && ledger.netWorth(today: today).amount == 50)
        // Only money and nothing else is not an empty ledger: the start page would hide it.
        ledger = Ledger()
        ledger.setCashInHand(500, today: today)
        #expect(!ledger.isEmpty && ledger.netWorth(today: today).lake == .water(WaterLevel(ratio: 1)))
    }

    // MARK: Below zero

    // covers: FR-CSH-004, FR-LAK-002
    @Test func belowZeroTheLakeIsStillNetWorth() {
        var ledger = example
        ledger.transactions = [record("s", .spending, 800)]
        var net = ledger.netWorth(today: today)
        #expect(net.cash == -800 && net.shortfall == 800 && net.amount == 2_400)
        #expect(net.owned == 3_200 && net.owed == 800 && net.debt == 0)
        #expect(net.lake == .water(WaterLevel(2_400, of: 3_200)) && net.lake.level.fraction == 0.75)
        ledger.debts = [Debt(id: "d", name: "D", count: 1, monthly: 400, firstPayment: today.adding(days: 1))]
        net = ledger.netWorth(today: today)
        #expect(net.debt == 400 && net.owed == 1_200 && net.amount == 2_000 && net.lake.level.fraction == 0.625)
        // More is missing than there is.
        ledger.put(record("s", .spending, 9_000))
        net = ledger.netWorth(today: today)
        #expect(net.amount == -6_200 && net.lake == .debtIsLarger && net.lake.level.fraction == 0)
        // And with nothing else at all.
        ledger = Ledger()
        ledger.put(record("s", .spending, 30))
        net = ledger.netWorth(today: today)
        #expect(net.amount == -30 && net.owned == 0 && net.lake == .debtIsLarger)
        ledger.setCashInHand(0, today: today)
        #expect(ledger.netWorth(today: today).amount == 0 && ledger.netWorth(today: today).lake == .nothingYet)
    }

    // MARK: Older files

    // covers: FR-CSH-003, FR-BAK-001, FR-SUM-003
    @Test func anOlderFileChangesNothingUntilThePersonChooses() throws {
        let file = try fixture("sample-before-cash")
        for isLedgerFile in [false, true] {
            let old = try Backup.read(file, today: today, isLedgerFile: isLedgerFile)
            var ledger = old.ledger
            #expect(old.repairs == 0 && ledger.settings.openingCash == nil && ledger.cashInHand(today: today) == nil)
            #expect(ledger.netWorth(today: today).amount == 214_400 && ledger.netWorth(today: today).cash == nil)
            // Saving it again doesn't decide it either.
            #expect(String(decoding: Backup.write(ledger), as: UTF8.self) == String(decoding: file, as: UTF8.self))
            // New records and money for the goal do what they did.
            ledger.put(record("new", .income, 1_000))
            #expect(ledger.netWorth(today: today).amount == 214_400)
            ledger.addToGoal(amount: 1_000, today: today)
            #expect(ledger.netWorth(today: today).amount == 215_400 && ledger.settings.openingCash == nil)
        }
    }

    // covers: FR-CSH-003
    @Test func theTwoChoices() throws {
        var ledger = try Ledger.beforeCash()
        // 1.237.040 came in, 844.180 was spent and 174.800 invested, added up outside the app.
        #expect(ledger.recordedCash(through: today) == 218_060 && ledger.cashFromRecords(today: today) == 218_060)
        ledger.countCashFromRecords()
        #expect(ledger.cashInHand(today: today) == 218_060 && ledger.netWorth(today: today).amount == 432_460)
        ledger = try .beforeCash()
        ledger.setCashInHand(15_000, today: today)
        #expect(ledger.settings.openingCash == -203_060)
        #expect(ledger.cashInHand(today: today) == 15_000 && ledger.netWorth(today: today).amount == 229_400)
    }

    /// "Nothing was there before the first record" is also true of what is put aside for the goal: it came out of them.
    // covers: FR-CSH-003, FR-GOL-003
    @Test func countingFromTheRecordsDoesNotCountGoalMoneyTwice() {
        var ledger = Ledger()
        ledger.put(record("i", .income, 50_000))
        ledger.settings.openingCash = nil
        ledger.addToGoal(amount: 20_000, today: today)
        #expect(ledger.netWorth(today: today).amount == 20_000)
        let shown = ledger.cashFromRecords(today: today)
        ledger.countCashFromRecords()
        #expect(shown == 30_000 && ledger.cashInHand(today: today) == shown, "what was shown is what comes")
        #expect(ledger.netWorth(today: today).amount == 50_000)
    }

    // Our own file from before, without a record in it, is as good as new: there is nothing to ask about.
    // covers: FR-CSH-002, FR-CSH-003
    @Test func aFileWithoutRecordsStartsAtZero() throws {
        let empty = Data(#"{"surum":1,"tx":[],"as":[],"de":[],"ay":[]}"#.utf8)
        #expect(try Backup.read(empty, today: today, isLedgerFile: true).ledger == Ledger())
        let withRecord = Data(#"{"surum":1,"tx":[{"id":"a","d":"2026-12-01","tur":"Gelir","kat":"Maaş","not":"","a":10}],"as":[],"de":[],"ay":[]}"#.utf8)
        #expect(try Backup.read(withRecord, today: today, isLedgerFile: true).ledger.settings.openingCash == nil)
        // A new ledger with a record says that it starts at 0, or it would be asked about after the next start.
        var ledger = Ledger()
        ledger.put(record("i", .income, 50))
        let again = try Backup.read(Backup.write(ledger), today: today, isLedgerFile: true).ledger
        #expect(again == ledger && again.cashInHand(today: today) == 50)
    }

    // MARK: Backup and restore

    // covers: FR-BAK-001, FR-CSH-001
    @Test func theBackupKeepsIt() throws {
        // Larger than what can be typed: it is a sum of many amounts.
        let huge = try #require(Decimal(exact: "123456789012345678901.25", wholeDigits: 30))
        for opening in [0, n("-203060.5"), huge] as [Decimal] {
            var ledger = example
            ledger.settings.openingCash = opening
            let backup = try Backup.read(Backup.write(ledger), today: today)
            #expect(backup.repairs == 0 && backup.ledger == ledger)
            #expect(RestorePlan(backup, into: Ledger()).applied(to: Ledger()) == ledger)
        }
        // One new key, in one place.
        var ledger = example
        ledger.extraGoals = [Goal(id: "trip", name: "Tatil", price: 1)]
        #expect(String(decoding: Backup.write(ledger), as: UTF8.self).components(separatedBy: #""ep":"#).count == 2)
    }

    /// The web version replaces its settings and its goal with the entry `genel` of a file, whatever is in it.
    // covers: FR-BAK-001
    @Test func aBackupOfRecordsAloneLeavesTheWebVersionsSettingsAlone() throws {
        var ledger = Ledger()
        ledger.put(record("i", .income, 50))
        let file = try #require(try JSONValue(Backup.write(ledger)).object)
        #expect(file["ay"] == .array([]) && file["ep"] == .number("0"))
    }

    // covers: FR-BAK-004, FR-CSH-003
    @Test(arguments: ["\"x\"", "true", "[]", "1e300"])
    func aDamagedValueIsCountedAndAskedFor(value: String) throws {
        let text = #"{"surum":1,"tx":[{"id":"a","d":"2026-12-01","tur":"Gelir","kat":"Maaş","not":"","a":10}],"ay":[{"id":"genel","usd":0,"vh":0,"hk":"","hf":0,"hm":0,"ha":0}],"ep":\#(value)}"#
        let backup = try Backup.read(Data(text.utf8), today: today)
        #expect(backup.ledger.settings.openingCash == nil && backup.repairs == 1)
    }

    // covers: FR-BAK-002, FR-CSH-003
    @Test func anOlderBackupOnANewPhoneIsAskedAbout() throws {
        var plan = RestorePlan(try Backup.read(fixture("sample-before-cash"), today: today), into: Ledger())
        for includesSettings in [true, false] {
            plan.includesSettings = includesSettings
            let restored = plan.applied(to: Ledger())
            #expect(restored.settings.openingCash == nil, "not counted from 0 without a word")
            #expect(restored.netWorth(today: today).cash == nil)
        }
        let cash = plan.cashInHand(today: today)
        #expect(cash.now == 0 && cash.after == nil && plan.cashInBackup(today: today) == nil)
    }

    // covers: FR-BAK-002, FR-CSH-003
    @Test func anOlderBackupOfTheSameRecordsKeepsWhatThePhoneKnows() throws {
        let file = try Backup.read(fixture("sample-before-cash"), today: today)
        var phone = file.ledger
        phone.setCashInHand(15_000, today: today)
        let spending = phone.transactions.first { $0.kind == .spending && $0.day <= today }, gone = try #require(spending)
        phone.deleteTransaction(gone.id)
        let plan = RestorePlan(file, into: phone)
        #expect(!plan.settings.contains { if case .openingCash = $0 { true } else { false } })
        #expect(plan.applied(to: phone).settings.openingCash == -203_060)
        // The file's records count from now on, and the preview can say so.
        let cash = plan.cashInHand(today: today)
        #expect(cash.now == 15_000 + gone.amount && cash.after == 15_000)
    }

    /// One coffee on a new phone, then the old backup. Counted on top of the coffee's opening amount of 0, its records would
    /// add 218.060 to net worth without a word.
    // covers: FR-BAK-002, FR-CSH-003
    @Test func anOlderBackupOfOtherRecordsIsAskedAbout() throws {
        var phone = Ledger()
        phone.put(record("coffee", .spending, 50))
        var plan = RestorePlan(try Backup.read(fixture("sample-before-cash"), today: today), into: phone)
        let restored = plan.applied(to: phone), cash = plan.cashInHand(today: today)
        #expect(restored.settings.openingCash == nil && restored.netWorth(today: today).amount == 214_400)
        #expect(cash.now == -50 && cash.after == nil)
        // A backup that knows its opening amount, and the person leaves the settings out: the same question.
        plan = RestorePlan(try Backup.read(Backup.write(example), today: today), into: phone)
        #expect(plan.cashInHand(today: today).after == 97_950)
        plan.includesSettings = false
        #expect(plan.cashInHand(today: today).after == nil)
        // A file without a record of income or spending says nothing about it.
        var assets = Ledger()
        assets.put(stock(3_200))
        assets.settings.openingCash = nil
        plan = RestorePlan(try Backup.read(Backup.write(assets), today: today), into: phone)
        #expect(plan.cashInHand(today: today).after == -50)
    }

    /// "Para ekle" lowers the opening amount by what it puts into "Birikim", and a restore merges the two on their own.
    // covers: FR-BAK-002, FR-CSH-001, FR-GOL-003
    @Test func aRestoreNeitherMakesNorLosesGoalMoney() throws {
        func file(_ ledger: Ledger) throws -> Backup { try Backup.read(Backup.write(ledger), today: today) }
        func worth(_ ledger: Ledger) -> Decimal { ledger.netWorth(today: today).amount }
        var start = Ledger()
        start.put(record("i", .income, 50_000))
        var saved = start
        saved.addToGoal(amount: 20_000, today: today)
        // The backup is from before the money was put aside. Nothing is deleted by a restore, so "Birikim" stays.
        var plan = RestorePlan(try file(start), into: saved)
        #expect(plan.changesNothing && worth(plan.applied(to: saved)) == 50_000)
        // The backup is from after it, and the settings are left out.
        plan = RestorePlan(try file(saved), into: start)
        for includesSettings in [true, false] {
            plan.includesSettings = includesSettings
            let after = plan.applied(to: start)
            #expect(worth(after) == 50_000 && after.cashInHand(today: today) == 30_000 && after.goalCash == 20_000, "\(includesSettings)")
            #expect(RestorePlan(try file(saved), into: after).applied(to: after) == after, "the same file twice")
        }
        // Through the web version, which drops the opening amount, and 10.000 more was put aside meanwhile.
        var web = try file(saved).ledger
        web.settings.openingCash = nil
        var more = saved
        more.addToGoal(amount: 10_000, today: today)
        plan = RestorePlan(try file(web), into: more)
        #expect(worth(more) == 50_000 && worth(plan.applied(to: more)) == 50_000)
        let cash = plan.cashInHand(today: today)
        #expect(cash.now == 20_000 && cash.after == 30_000)
        // Two phones put money aside on their own: two assets, and neither counts for nothing.
        var other = start
        other.addToGoal(amount: 5_000, today: today)
        let both = RestorePlan(try file(other), into: saved).applied(to: saved)
        #expect(both.goalCash == 25_000 && both.cashInHand(today: today) == 25_000 && worth(both) == 50_000)
        // "Birikim" got another name here, and an older file gives it the old one back. It is the same money.
        var renamed = saved
        renamed.assets[0].name = "Vadeli hesap"
        plan = RestorePlan(try file(web), into: renamed)
        #expect(plan.applied(to: renamed).goalCash == 20_000 && worth(plan.applied(to: renamed)) == 50_000)
        // A new phone.
        #expect(RestorePlan(try file(saved), into: Ledger()).applied(to: Ledger()) == saved)
    }

    // covers: FR-BAK-002, FR-CSH-001
    @Test func aBackupBringsItsOwnOpeningAmount() throws {
        var mine = example, theirs = example
        mine.settings.openingCash = 7_000
        theirs.settings.openingCash = 0
        var plan = RestorePlan(try Backup.read(Backup.write(theirs), today: today), into: mine)
        // Zero is an answer, not a gap.
        #expect(plan.settings == [.openingCash(old: 7_000, new: 0)] && !plan.changesNothing)
        let cash = plan.cashInHand(today: today)
        #expect(cash.now == 105_000 && cash.after == 98_000 && plan.cashInBackup(today: today) == 98_000)
        plan.includesSettings = false
        #expect(plan.changesNothing && plan.applied(to: mine) == mine)
        // A phone that hasn't chosen yet learns it from the file.
        mine.settings.openingCash = nil
        plan.includesSettings = true
        #expect(RestorePlan(try Backup.read(Backup.write(theirs), today: today), into: mine).settings == [.openingCash(old: nil, new: 0)])
        #expect(plan.applied(to: mine) == theirs)
        // A file without records has nothing to say about it.
        #expect(RestorePlan(try Backup.read(Backup.write(Ledger()), today: today), into: example).changesNothing)
    }

    // MARK: Widgets

    // covers: FR-WID-001, FR-STO-002, FR-CSH-001
    @Test func theWidgetFollowsRecordsDatedAhead() throws {
        var ledger = example
        ledger.put(record("rent", .spending, 1_000, on: today.adding(days: 2)))
        ledger.put(record("moved", .transfer, 50, on: today.adding(days: 3)))
        ledger.put(record("late", .spending, 200_000, on: today.adding(days: 62)))
        ledger.put(record("too late", .income, 9, on: today.adding(days: 63)))
        let snapshot = try #require(WidgetSnapshot(data: WidgetSnapshot(ledger, today: today).data))
        #expect(snapshot.cashDays(after: today) == [today.adding(days: 2), today.adding(days: 62)], "a transfer changes nothing")
        for offset in 0...62 {
            let day = today.adding(days: offset), net = ledger.netWorth(today: day)
            #expect(snapshot.netWorth(on: day) == net.amount && snapshot.lake(on: day) == net.lake && snapshot.shortfall(on: day) == net.shortfall)
        }
        #expect(snapshot.shortfall(on: snapshot.lastDay) == 103_000)
        let hidden = WidgetSnapshot(ledger, today: today, hidesAmounts: true), text = String(decoding: hidden.data, as: UTF8.self)
        #expect(hidden.lake(on: today) == nil && hidden.cashDays(after: today).isEmpty && !text.contains("cash"))
        // What says nothing about it, an older file, still opens.
        let old = WidgetSnapshot(try .beforeCash(), today: today)
        #expect(!String(decoding: old.data, as: UTF8.self).contains("cash"))
        #expect(WidgetSnapshot(data: old.data)?.netWorth(on: today) == 214_400)
    }
}
