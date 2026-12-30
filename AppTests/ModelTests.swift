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

    func open(sample: Bool = false) -> AppModel {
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

    // covers: FR-STO-001
    @Test func aChangeIsOnTheDiskAndOnTheScreen() {
        let model = phone.open()
        #expect(model.ledger.isEmpty && model.loadProblem == nil)
        #expect(model.change { $0.put(record(5)) })
        #expect(model.ledger.transactions.count == 1)
        #expect(phone.savedLedger == model.ledger)
        #expect(phone.open().ledger == model.ledger)
    }

    // covers: FR-STO-001, FR-STO-003
    @Test func aFailedSaveChangesNothing() {
        let model = phone.open()
        model.change { $0.put(record(5)) }
        let before = model.ledger
        phone.files.writeError = .fileWriteOutOfSpace
        #expect(!model.change { $0.put(record(6)) })
        #expect(model.ledger == before)
        #expect(model.saveProblem?.problem == .full && model.saveProblem?.wasDeletion == false)
        model.saveProblem = nil
        #expect(!model.deleteTransaction("a"))
        #expect(model.ledger == before && model.lastDeletion == nil)
        #expect(model.saveProblem?.wasDeletion == true)
        phone.files.writeError = nil
        #expect(model.deleteTransaction("a"))
    }

    // covers: FR-STO-001, FR-STO-003
    @Test func aDamagedFileStopsEverythingAndStays() throws {
        let file = phone.files.folder.appendingPathComponent(LedgerStore.fileName), damaged = Data("bozuk".utf8)
        try FileManager.default.createDirectory(at: phone.files.folder, withIntermediateDirectories: true)
        try damaged.write(to: file)
        let model = phone.open()
        #expect(model.loadProblem == .damaged)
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
    @Test func repairsAreToldOnce() throws {
        let original = Data(#"{"surum":1,"tx":[{"id":"a","d":"2026-12-01","tur":"Gelir","kat":"K","not":"","a":"?"}],"as":[],"de":[],"ay":[]}"#.utf8)
        try FileManager.default.createDirectory(at: phone.files.folder, withIntermediateDirectories: true)
        try original.write(to: phone.files.folder.appendingPathComponent(LedgerStore.fileName))
        let model = phone.open()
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
        #expect(phone.open().repairs == 0)
        #expect(try Data(contentsOf: phone.files.folder.appendingPathComponent("ledger-before-repair.json")) == original)
        #expect(Phone().open().repairs == 0)
    }

    // covers: FR-STO-002
    @Test func aLockedPhoneIsWaitedFor() {
        phone.open().change { $0.put(record(5)) }
        phone.files.readError = .fileReadNoPermission
        let model = phone.open()
        #expect(model.loadProblem == .locked)
        model.refresh()
        #expect(model.loadProblem == .locked)
        #expect(!model.change { $0.put(record(6)) })
        phone.files.readError = nil
        model.refresh()
        #expect(model.loadProblem == nil && model.ledger.transactions.map(\.amount) == [5])
    }

    // covers: FR-STO-004
    @Test func undoLastsUntilTheNextChange() {
        let model = phone.open()
        model.change { $0 = Ledger.sample(today: phone.today) }
        let before = model.ledger
        #expect(model.deleteAsset(before.assets[2].id))
        #expect(model.lastDeletion == .asset(before.assets[2], at: 2))
        #expect(phone.savedLedger?.assets.count == 6)
        #expect(model.undoDeletion())
        #expect(model.ledger == before && phone.savedLedger == before && model.lastDeletion == nil)
        #expect(!model.undoDeletion())

        model.deleteGoal(Goal.mainID)
        #expect(!model.ledger.goalProgress.isSet)
        #expect(model.undoDeletion() && model.ledger == before)

        model.deleteDebt(before.debts[0].id)
        model.change { $0.put(record(5)) }
        #expect(model.lastDeletion == nil)
        #expect(!model.deleteTransaction("nobody"))
    }

    // covers: FR-SUM-003
    @Test func theSampleIsNeverWritten() {
        let model = phone.open()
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
        #expect(model.ledger == own && !model.isSample && model.lastDeletion == nil)
        #expect(phone.open(sample: true).isSample)
    }

    // covers: FR-CAL-002
    @Test func aNewDayIsNoticed() {
        let model = phone.open()
        model.change { $0 = Ledger.sample(today: phone.today) }
        #expect(phone.snapshots.last?.day == phone.today)
        phone.today = Day("2027-01-10")!
        #expect(model.today.text == "2026-12-29")
        model.refresh()
        #expect(model.today.text == "2027-01-10")
        #expect(phone.snapshots.last?.day == phone.today)
        #expect(phone.snapshots.last?.netWorth(on: phone.today) == model.ledger.netWorth(today: phone.today).amount)
    }

    // covers: FR-STO-002
    @Test func widgetsHearOfTheLockAndOnlyOfWhatChanged() {
        let model = phone.open()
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
        #expect(phone.open().device.isLockOn)
    }

    /// The damaged file is aside by then, so only the problem itself can say that it was a restore.
    // covers: FR-STO-003, FR-BAK-002
    @Test func aRestoreOverADamagedFileThatFailsSaysSo() throws {
        let file = phone.files.folder.appendingPathComponent(LedgerStore.fileName), damaged = Data("bozuk".utf8)
        try FileManager.default.createDirectory(at: phone.files.folder, withIntermediateDirectories: true)
        try damaged.write(to: file)
        let model = phone.open()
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
    @Test func aPlanIsCarriedOutInOneWrite() throws {
        let model = phone.open()
        model.change { $0.put(record(5)); $0.settings.dollarRate = 45 }
        let plan = try model.restorePlan(from: Backup.write(Ledger.sample(today: phone.today)))
        #expect(plan.settings.contains(.dollarRate(old: 45, new: 40)))
        phone.files.writeError = .fileWriteOutOfSpace
        #expect(!model.restore(plan))
        #expect(model.saveProblem?.attempt == .restore)
        #expect(model.ledger.recordCount == 1)
        phone.files.writeError = nil
        #expect(model.restore(plan))
        #expect(model.ledger.recordCount == 139 && phone.savedLedger == model.ledger)
        #expect(model.backupFileName == "Bütçem Evde yedek 2026-12-29.json")
        #expect(throws: AppModel.RestoreProblem.notABackup) { try model.restorePlan(from: Data("{}".utf8)) }
        #expect(throws: AppModel.RestoreProblem.unknownVersion) { try model.restorePlan(from: Data(#"{"surum":2}"#.utf8)) }
        #expect(throws: AppModel.RestoreProblem.self) { try model.restorePlan(from: phone.files.folder.appendingPathComponent("yok.json")) }
    }

    // covers: FR-SEC-001, FR-LAK-005
    @Test func settingsOfThisPhone() {
        let device = phone.open().device
        #expect(!device.isLockOn && device.isDropSoundOn && !device.areRemindersOn && device.reminderLead == .dayBefore)
        device.isDropSoundOn = false
        device.areRemindersOn = true
        device.reminderLead = .threeDaysBefore
        #expect(!DropSound(defaults: phone.defaults).isOn)
        let again = phone.open().device
        #expect(!again.isDropSoundOn && again.areRemindersOn && again.reminderLead == .threeDaysBefore)
    }
}
