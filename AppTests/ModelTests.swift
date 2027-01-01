import Foundation
import MoneyCore
import Testing
@testable import Sip

/// A real folder whose disk can be made full or locked.
private final class TestFiles: FileAccess, @unchecked Sendable {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    var readError: CocoaError.Code?, writeError: CocoaError.Code?
    private let disk = DiskFiles()

    deinit { try? FileManager.default.removeItem(at: folder) }

    func read(_ file: URL) throws -> Data {
        if let readError { throw CocoaError(readError) }
        return try disk.read(file)
    }
    func write(_ data: Data, to file: URL, protection: FileProtection) throws {
        if let writeError { throw CocoaError(writeError) }
        try disk.write(data, to: file, protection: protection)
    }
    func move(_ file: URL, to target: URL) throws { try disk.move(file, to: target) }
    func names(in folder: URL) throws -> [String] { try disk.names(in: folder) }
    func remove(_ file: URL) throws { try disk.remove(file) }
}

/// A clock, a disk, settings and widgets that belong to one test.
@MainActor
private final class Phone {
    let files = TestFiles()
    let defaults: UserDefaults
    var today = Day("2026-12-29")!
    var snapshots: [WidgetSnapshot] = []
    var widgetsAnswer = true

    init() {
        let name = "ModelTests-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
    }

    /// The app after its first reading.
    func open(sample: Bool = false) async -> AppModel {
        let model = start(sample: sample)
        await model.loaded()
        return model
    }
    /// The app at its first moment.
    func start(sample: Bool = false) -> AppModel {
        AppModel(store: LedgerStore(folder: files.folder, files: files), defaults: defaults, language: .turkish, showsSample: sample,
                 clock: { self.today }, publish: { self.snapshots.append($0); return self.widgetsAnswer })
    }
    var savedLedger: Ledger? {
        (try? Data(contentsOf: files.folder.appendingPathComponent(LedgerStore.fileName))).flatMap { try? Backup.read($0, today: today).ledger }
    }
}

@MainActor
struct ModelTests {
    private let phone = Phone()
    private func record(_ amount: Decimal, id: String = "a") -> LedgerTransaction {
        LedgerTransaction(id: id, day: phone.today, category: TransactionCategory(.groceries), amount: amount)
    }

    private func openWithRecords() async -> (model: AppModel, before: Ledger) {
        let model = await phone.open()
        model.change { $0 = Ledger.sample(today: phone.today) }
        return (model, model.ledger)
    }

    // covers: FR-STO-001
    @Test func aChangeIsOnTheDiskAndOnTheScreen() async {
        let model = await phone.open()
        #expect(model.ledger.isEmpty && model.loadProblem == nil)
        #expect(model.change { $0.put(record(5)) })
        #expect(model.ledger.transactions.count == 1)
        #expect(phone.savedLedger == model.ledger)
        #expect(await phone.open().ledger == model.ledger)
    }

    // covers: FR-STO-001, FR-STO-003
    @Test func aFailedSaveChangesNothing() async {
        let model = await phone.open()
        model.change { $0.put(record(5)) }
        let before = model.ledger
        phone.files.writeError = .fileWriteOutOfSpace
        #expect(!model.change { $0.put(record(6)) })
        #expect(model.ledger == before)
        #expect(model.saveProblem?.problem == .full && model.saveProblem?.wasDeletion == false)
        model.saveProblem = nil
        #expect(!model.deleteTransaction("a"))
        #expect(model.ledger == before && model.deletions.isEmpty)
        #expect(model.saveProblem?.wasDeletion == true)
        phone.files.writeError = nil
        #expect(model.deleteTransaction("a"))
    }

    // covers: FR-STO-001, FR-STO-003
    @Test func aDamagedFileStopsEverythingAndStays() async throws {
        let file = phone.files.folder.appendingPathComponent(LedgerStore.fileName), damaged = Data("bozuk".utf8)
        try FileManager.default.createDirectory(at: phone.files.folder, withIntermediateDirectories: true)
        try damaged.write(to: file)
        let model = await phone.open()
        #expect(model.loadProblem == .damaged)
        #expect(!model.loadsNow(), "the page says that it still can't be read")
        #expect(!model.change { $0.put(record(5)) })
        #expect(try Data(contentsOf: file) == damaged)
        #expect(model.file.lastPathComponent == file.lastPathComponent)
        #expect(model.backup == nil && phone.snapshots.isEmpty)

        // Restoring a backup moves the damaged file aside first.
        let plan = try model.restorePlan(from: Backup.write(Ledger.sample(today: phone.today)))
        #expect(try Data(contentsOf: file) == damaged, "a preview writes nothing")
        #expect(model.restore(plan))
        #expect(model.loadProblem == nil && model.ledger == Ledger.sample(today: phone.today))
        #expect(try phone.files.names(in: phone.files.folder).sorted() == ["ledger-damaged-2026-12-29.json", "ledger.json"])

        // Deleting everything deletes that copy too.
        #expect(model.eraseEverything())
        #expect(model.ledger.isEmpty && phone.savedLedger == Ledger())
        #expect(try phone.files.names(in: phone.files.folder) == ["ledger.json"])
    }

    // covers: FR-STO-003, FR-BAK-004
    @Test func repairsAreToldOnce() async throws {
        let original = Data(#"{"surum":1,"tx":[{"id":"a","d":"2026-12-01","tur":"Gelir","kat":"K","not":"","a":"?"}],"as":[],"de":[],"ay":[]}"#.utf8)
        try FileManager.default.createDirectory(at: phone.files.folder, withIntermediateDirectories: true)
        try original.write(to: phone.files.folder.appendingPathComponent(LedgerStore.fileName))
        let model = await phone.open()
        #expect(model.repairs == 1 && model.loadProblem == nil && model.ledger.transactions.map(\.amount) == [0])
        model.openSample()
        #expect(model.repairs == 0)
        model.repairs = 0
        model.closeSample()
        #expect(model.repairs == 1, "the sample doesn't hide it for good")
        model.repairs = 0
        #expect(model.repairs == 0)
        // Saving writes a clean file and keeps the old one.
        #expect(model.change { $0.put(record(5)) })
        #expect(await phone.open().repairs == 0)
        #expect(try Data(contentsOf: phone.files.folder.appendingPathComponent("ledger-before-repair.json")) == original)
        #expect(await Phone().open().repairs == 0)
    }

    // covers: FR-STO-002
    @Test func aLockedPhoneIsWaitedFor() async {
        await phone.open().change { $0.put(record(5)) }
        phone.files.readError = .fileReadNoPermission
        let model = await phone.open()
        #expect(model.loadProblem == .locked)
        model.refresh()
        #expect(model.loadProblem == .locked)
        #expect(!model.change { $0.put(record(6)) })
        phone.files.readError = nil
        model.refresh()
        #expect(model.loadProblem == nil && model.ledger.transactions.map(\.amount) == [5])
    }

    // covers: FR-STO-004
    @Test func whatWasDeletedComesBackOneAfterTheOther() async {
        let (model, before) = await openWithRecords()
        #expect(model.deleteAsset(before.assets[2].id))
        #expect(model.deleteAsset(before.assets[0].id))
        #expect(model.deleteGoal(Goal.mainID))
        #expect(model.deletions == [.asset(before.assets[2], at: 2), .asset(before.assets[0], at: 0), .goal(before.goal, at: 0)])
        #expect(phone.savedLedger?.assets.count == 4 && !model.ledger.goalProgress.isSet)
        // The bar offers each of them, the last one first.
        #expect(model.offeredDeletion == .goal(before.goal, at: 0) && model.undoDeletion())
        #expect(model.offeredDeletion == .asset(before.assets[0], at: 0) && model.undoDeletion())
        #expect(model.offeredDeletion == .asset(before.assets[2], at: 2) && model.undoDeletion())
        #expect(model.ledger == before && phone.savedLedger == before && model.offeredDeletion == nil)
        #expect(!model.undoDeletion() && !model.deleteTransaction("nobody") && model.deletions.isEmpty)
    }

    /// After ten seconds, or after another change, only the bar is gone.
    // covers: FR-STO-004
    @Test func aDeletionCanBeUndoneAfterTheBarIsGone() async {
        let (model, before) = await openWithRecords()
        model.deleteDebt(before.debts[0].id)
        model.stopOfferingUndo()
        #expect(model.offeredDeletion == nil && model.deletions.count == 1)
        model.deleteTransaction(before.transactions[3].id)
        model.change { $0.put(record(5)) }
        #expect(model.offeredDeletion == nil && model.deletions.count == 2)
        #expect(model.undoDeletion() && model.ledger.transactions[3] == before.transactions[3])
        // The bar doesn't come back for something that was deleted long ago.
        #expect(model.offeredDeletion == nil && model.undoDeletion() && model.ledger.debts == before.debts)
        #expect(model.ledger.transactions.last?.amount == 5)
    }

    // covers: FR-STO-004
    @Test func anUndoOverwritesNoNewGoal() async {
        let (model, before) = await openWithRecords()
        model.deleteTransaction(before.transactions[0].id)
        model.deleteGoal(Goal.mainID)
        model.change { $0.goal = Goal(id: Goal.mainID, name: "Tekne", price: 5) }
        #expect(model.deletions == [.transaction(before.transactions[0], at: 0)])
        #expect(model.undoDeletion() && model.ledger.goal.name == "Tekne" && model.ledger.transactions == before.transactions)
    }

    // covers: FR-STO-004, FR-BAK-002
    @Test func otherRecordsHaveNothingToUndo() async throws {
        let (model, before) = await openWithRecords()
        func delete() { #expect(model.deleteAsset(model.ledger.assets[0].id) && !model.deletions.isEmpty) }
        delete()
        let plan = try model.restorePlan(from: Backup.write(before))
        phone.files.writeError = .fileWriteOutOfSpace
        #expect(!model.restore(plan) && model.deletions.count == 1)
        phone.files.writeError = nil
        #expect(model.restore(plan) && model.deletions.isEmpty && model.offeredDeletion == nil)
        delete()
        model.openSample()
        #expect(model.deletions.isEmpty)
        delete()
        model.closeSample()
        #expect(model.deletions.isEmpty && model.ledger.assets.count == before.assets.count - 1)
        delete()
        #expect(model.eraseEverything() && model.deletions.isEmpty && !model.undoDeletion())
    }

    // covers: FR-STO-003, FR-STO-004
    @Test func anUndoThatCannotBeSavedIsOfferedAgain() async {
        let (model, before) = await openWithRecords()
        model.deleteAsset(before.assets[1].id)
        model.stopOfferingUndo()
        phone.files.writeError = .fileWriteOutOfSpace
        let round = model.undoRound
        #expect(!model.undoDeletion() && model.saveProblem?.attempt == .undo)
        #expect(model.offeredDeletion == .asset(before.assets[1], at: 1) && model.undoRound > round)
        phone.files.writeError = nil
        #expect(model.undoDeletion() && model.ledger == before)
    }

    /// Shaking the phone goes through the undo manager.
    // covers: FR-STO-004
    @Test func oneShakeBringsBackOneRecord() async {
        let (model, before) = await openWithRecords()
        let manager = UndoManager()
        model.deleteAsset(before.assets[4].id)
        model.registerUndo(with: manager)
        model.deleteAsset(before.assets[1].id)
        model.registerUndo(with: manager)
        manager.undo()
        #expect(model.deletions == [.asset(before.assets[4], at: 4)])
        model.registerUndo(with: manager)
        manager.undo()
        #expect(model.ledger == before)
        model.registerUndo(with: manager)
        #expect(!manager.canUndo)
    }

    // covers: FR-GOL-005
    @Test func addedMoneyCanBeTakenBack() async throws {
        let (model, before) = await openWithRecords()
        let further = try #require(before.extraGoals.first)
        for goal in [Goal.mainID, further.id] {
            #expect(model.addMoney(5_000, to: goal) && model.ledger != before && phone.savedLedger == model.ledger)
            // A sheet still covers the page, so the bar's time hasn't begun.
            #expect(model.addition?.amount == 5_000 && model.offeredAddition == nil)
            model.offerAddition()
            #expect(model.offeredAddition != nil && model.undoLast())
            #expect(model.ledger == before && phone.savedLedger == before)
            #expect(model.addition == nil && model.offeredAddition == nil)
        }
        #expect(!model.undoLast())
        // Nothing went in, so there is nothing to take back.
        #expect(model.addMoney(0, to: Goal.mainID) && model.addMoney(5, to: "nobody") && model.addition == nil)
    }

    /// Taking it back restores all records as they were, so it must be gone as soon as anything else changes.
    // covers: FR-GOL-005
    @Test func takingMoneyBackNeverTakesAnythingElse() async throws {
        let (model, before) = await openWithRecords()
        func add() {
            #expect(model.addMoney(5_000, to: Goal.mainID))
            model.offerAddition()
            #expect(model.offeredAddition != nil)
        }
        add()
        model.change { $0.put(record(5)) }
        #expect(model.offeredAddition == nil && !model.undoLast())
        #expect(model.ledger.transactions.contains { $0.id == "a" } && model.ledger.goalProgress.saved == before.goalProgress.saved + 5_000)
        add()
        model.deleteDebt(before.debts[0].id)
        #expect(model.offeredAddition == nil && model.offeredDeletion != nil && model.undoLast())
        #expect(model.ledger.debts == before.debts && model.ledger.goalProgress.saved == before.goalProgress.saved + 10_000)
        add()
        let plan = try model.restorePlan(from: Backup.write(before))
        #expect(model.restore(plan) && model.addition == nil)
        add()
        model.openSample()
        #expect(model.addition == nil)
        add()
        model.closeSample()
        #expect(model.addition == nil && !model.undoLast())
    }

    /// By shaking the phone too, when the bar is gone, and the last thing first.
    // covers: FR-GOL-005, FR-STO-004
    @Test func aShakeTakesTheMoneyBackBeforeAnOlderDeletion() async {
        let (model, before) = await openWithRecords()
        let manager = UndoManager()
        model.deleteTransaction(before.transactions[0].id)
        let deleted = model.ledger
        model.addMoney(5_000, to: Goal.mainID)
        model.offerAddition()
        model.stopOfferingUndo()
        #expect(model.offeredAddition == nil && model.offeredDeletion == nil)
        model.registerUndo(with: manager)
        manager.undo()
        #expect(model.ledger == deleted)
        model.registerUndo(with: manager)
        manager.undo()
        #expect(model.ledger == before)
    }

    // covers: FR-GOL-005, FR-STO-003
    @Test func moneyThatCannotBeTakenBackStaysAndIsOfferedAgain() async {
        let (model, before) = await openWithRecords()
        phone.files.writeError = .fileWriteOutOfSpace
        #expect(!model.addMoney(5_000, to: Goal.mainID) && model.addition == nil && model.ledger == before)
        phone.files.writeError = nil
        model.addMoney(5_000, to: Goal.mainID)
        let after = model.ledger
        phone.files.writeError = .fileWriteOutOfSpace
        #expect(!model.undoLast() && model.ledger == after)
        #expect(model.saveProblem?.attempt == .undo && model.offeredAddition != nil)
        phone.files.writeError = nil
        #expect(model.undoLast() && model.ledger == before)
    }

    // covers: FR-STO-004
    @Test func theUndoBarNamesWhatWasDeleted() {
        #expect(Ledger.Deletion.transaction(record(5), at: 0).name == "Market kaydı")
        #expect(Ledger.Deletion.goal(Goal(name: "Tatil"), at: 0).name == "Tatil")
        // A goal of an old backup.
        #expect(Ledger.Deletion.goal(Goal(), at: 0).name == "Hedef")
        #expect(Ledger.Deletion.debt(Debt(name: "", kind: .loan, count: 1, monthly: 1, firstPayment: phone.today), at: 0).name == "Kredi")
    }

    // covers: FR-SUM-003
    @Test func theSampleIsNeverWritten() async {
        let model = await phone.open()
        model.change { $0.put(record(5)) }
        let own = model.ledger, count = phone.snapshots.count
        model.openSample()
        #expect(model.isSample && model.ledger.netWorth(today: model.today).amount == 214_400)
        #expect(model.change { $0.put(record(7, id: "b")) })
        #expect(model.deleteTransaction("b") && model.undoDeletion() && model.ledger.transactions.last?.id == "b")
        #expect(!model.eraseEverything())
        #expect(phone.savedLedger == own && phone.snapshots.count == count)
        #expect(model.backup?.data == Backup.write(own), "a backup never holds the sample")
        model.closeSample()
        #expect(model.ledger == own && !model.isSample && model.deletions.isEmpty)
        #expect(await phone.open(sample: true).isSample)
    }

    /// The sample has its own way to save, so it needs its own look: the other test only changes the person's records.
    // covers: FR-GOL-005
    @Test func addedMoneyInTheSampleIsForgottenToo() async {
        let model = await phone.open(sample: true), before = model.ledger
        #expect(model.addMoney(5_000, to: Goal.mainID))
        model.offerAddition()
        #expect(model.offeredAddition != nil && model.undoLast() && model.ledger == before)
        #expect(model.addMoney(5_000, to: Goal.mainID))
        model.offerAddition()
        #expect(model.change { $0.put(record(5)) } && model.addition == nil && model.offeredAddition == nil)
        #expect(!model.undoLast() && model.ledger.transactions.contains { $0.id == "a" })
    }

    // covers: FR-CAL-002
    @Test func aNewDayIsNoticed() async {
        let model = await phone.open()
        model.change { $0 = Ledger.sample(today: phone.today) }
        #expect(phone.snapshots.last?.day == phone.today)
        phone.today = Day("2027-01-10")!
        #expect(model.today.text == "2026-12-29")
        model.refresh()
        #expect(model.today.text == "2027-01-10")
        #expect(phone.snapshots.last?.day == phone.today)
        #expect(phone.snapshots.last?.netWorth(on: phone.today) == model.ledger.netWorth(today: phone.today).amount)
    }

    /// The app stays open over midnight, and a salary was written down for the next day.
    // covers: FR-CSH-001, FR-CAL-002
    @Test func aRecordDatedAheadCountsWhenItsDayComes() async {
        let (model, _) = await openWithRecords()
        let tomorrow = Day("2026-12-30")!
        model.change { $0.put(LedgerTransaction(day: tomorrow, kind: .income, category: TransactionCategory(.salary), amount: 1_000)) }
        #expect(model.ledger.cashInHand(today: model.today) == 15_000)
        phone.today = tomorrow
        #expect(phone.snapshots.last?.netWorth(on: tomorrow) == model.ledger.netWorth(today: tomorrow).amount, "the widget before the app was opened")
        model.refresh()
        #expect(model.today == tomorrow && model.ledger.cashInHand(today: model.today) == 16_000)
        #expect(phone.snapshots.last?.netWorth(on: tomorrow) == model.ledger.netWorth(today: tomorrow).amount)
    }

    // covers: FR-STO-002
    @Test func widgetsHearOfTheLockAndOnlyOfWhatChanged() async {
        let model = await phone.open()
        model.change { $0 = Ledger.sample(today: phone.today) }
        let count = phone.snapshots.count
        model.refresh()
        #expect(phone.snapshots.count == count)
        phone.widgetsAnswer = false
        model.device.isLockOn = true
        #expect(phone.snapshots.last?.hidesAmounts == true)
        #expect(phone.snapshots.last?.netWorth(on: phone.today) == nil)
        // It couldn't be handed over, so it is tried again.
        phone.widgetsAnswer = true
        model.refresh()
        #expect(phone.snapshots.count == count + 2)
        #expect(await phone.open().device.isLockOn)
    }

    /// The damaged file is aside by then, so only the problem itself can say that it was a restore.
    // covers: FR-STO-003, FR-BAK-002
    @Test func aRestoreOverADamagedFileThatFailsSaysSo() async throws {
        let file = phone.files.folder.appendingPathComponent(LedgerStore.fileName), damaged = Data("bozuk".utf8)
        try FileManager.default.createDirectory(at: phone.files.folder, withIntermediateDirectories: true)
        try damaged.write(to: file)
        let model = await phone.open()
        let plan = try model.restorePlan(from: Backup.write(Ledger.sample(today: phone.today)))
        phone.files.writeError = .fileWriteOutOfSpace
        #expect(!model.restore(plan))
        #expect(model.saveProblem?.attempt == .restore && model.loadProblem == nil && model.ledger.isEmpty)
        let aside = phone.files.folder.appendingPathComponent("ledger-damaged-2026-12-29.json")
        #expect(try Data(contentsOf: aside) == damaged)
        phone.files.writeError = nil
        #expect(model.restore(plan))
        #expect(phone.savedLedger == Ledger.sample(today: phone.today))
    }

    // covers: FR-BAK-002
    @Test func aPlanIsCarriedOutInOneWrite() async throws {
        let model = await phone.open()
        model.change { $0.put(record(5)); $0.settings.dollarRate = 45 }
        let plan = try model.restorePlan(from: Backup.write(Ledger.sample(today: phone.today)))
        #expect(plan.settings.contains(.dollarRate(old: 45, new: 40)))
        phone.files.writeError = .fileWriteOutOfSpace
        #expect(!model.restore(plan))
        #expect(model.saveProblem?.attempt == .restore)
        #expect(model.ledger.recordCount == 1)
        phone.files.writeError = nil
        #expect(model.restore(plan))
        #expect(model.ledger.recordCount == 138 && phone.savedLedger == model.ledger)
        #expect(model.backupFileName == "Bütçem Evde yedek 2026-12-29.json")
        #expect(throws: AppModel.RestoreProblem.notABackup) { try model.restorePlan(from: Data("{}".utf8)) }
        #expect(throws: AppModel.RestoreProblem.unknownVersion) { try model.restorePlan(from: Data(#"{"surum":2}"#.utf8)) }
        #expect(throws: AppModel.RestoreProblem.self) { try model.restorePlan(from: phone.files.folder.appendingPathComponent("yok.json")) }
    }

    /// The limit is for new records. What comes back from a backup, from the disk or from "Geri al" existed already.
    // covers: FR-CAL-003, FR-STO-004, FR-BAK-001
    @Test func whatComesBackKeepsAnyDay() async throws {
        let far = Day("2062-12-29")!, model = await phone.open()
        var old = Ledger()
        old.put(LedgerTransaction(id: "far", day: far, amount: 5))
        old.put(Debt(id: "plan", name: "Plan", count: 3, monthly: 5, firstPayment: far))
        let plan = try model.restorePlan(from: Backup.write(old))
        #expect(model.restore(plan))
        #expect(model.ledger == old && phone.savedLedger == old)
        #expect(model.deleteTransaction("far") && model.deleteDebt("plan") && model.ledger.isEmpty)
        #expect(model.undoLast() && model.undoLast())
        #expect(model.ledger == old)
        #expect(await phone.open().ledger == old)
    }

    // covers: FR-SEC-001, FR-LAK-005
    @Test func settingsOfThisPhone() async {
        let device = await phone.open().device
        #expect(!device.isLockOn && device.isDropSoundOn && !device.areRemindersOn && device.reminderLead == .dayBefore)
        device.isDropSoundOn = false
        device.areRemindersOn = true
        device.reminderLead = .threeDaysBefore
        #expect(!DropSound(defaults: phone.defaults).isOn)
        let again = await phone.open().device
        #expect(!again.isDropSoundOn && again.areRemindersOn && again.reminderLead == .threeDaysBefore)
    }
}
