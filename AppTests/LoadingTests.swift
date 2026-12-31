import Foundation
import MoneyCore
import Testing
@testable import Sip

/// A real folder whose first answer comes when the test lets it.
private final class SlowFiles: FileAccess, @unchecked Sendable {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    private let gate = DispatchSemaphore(value: 0)
    private let guarded = NSLock()
    private var answersLocked = 0
    private let disk = DiskFiles()

    init(_ ledger: Ledger, lockedAnswers: Int = 0) throws {
        answersLocked = lockedAnswers
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Backup.write(ledger).write(to: file)
    }
    deinit { try? FileManager.default.removeItem(at: folder) }

    var file: URL { folder.appendingPathComponent(LedgerStore.fileName) }
    /// From now on every answer comes at once.
    func answer() { gate.signal() }

    func read(_ file: URL) throws -> Data {
        gate.wait()
        gate.signal()
        let isLocked = guarded.withLock {
            answersLocked -= 1
            return answersLocked >= 0
        }
        if isLocked { throw CocoaError(.fileReadNoPermission) }
        return try disk.read(file)
    }
    func write(_ data: Data, to file: URL, protection: FileProtection) throws { try disk.write(data, to: file, protection: protection) }
    func move(_ file: URL, to target: URL) throws { try disk.move(file, to: target) }
    func names(in folder: URL) throws -> [String] { try disk.names(in: folder) }
    func remove(_ file: URL) throws { try disk.remove(file) }
}

/// The moment between the start of the app and the end of the first reading (ADR-0018).
@MainActor
struct LoadingTests {
    private final class Widgets { var snapshots: [WidgetSnapshot] = [] }
    private final class Clock { var today = Day("2026-12-29")! }
    private let widgets = Widgets(), clock = Clock()
    private var sample: Ledger { .sample(today: Day("2026-12-29")!) }
    private var record: LedgerTransaction { LedgerTransaction(id: "new", day: clock.today, amount: 5) }

    private func start(_ files: SlowFiles, showsSample: Bool = false) -> AppModel {
        AppModel(store: LedgerStore(folder: files.folder, files: files), defaults: UserDefaults(suiteName: UUID().uuidString)!,
                 language: .turkish, showsSample: showsSample, clock: { [clock] in clock.today },
                 publish: { [widgets] in widgets.snapshots.append($0); return true })
    }

    // covers: FR-STO-001, FR-STO-002, FR-NTF-001
    @Test func untilTheFileIsReadNothingIsDone() async throws {
        let files = try SlowFiles(sample), before = try Data(contentsOf: files.file)
        let model = start(files)
        #expect(model.isLoading && model.ledger.isEmpty && model.loadProblem == nil)
        #expect(!model.change { $0.put(record) })
        #expect(!model.deleteGoal(Goal.mainID) && !model.eraseEverything() && !model.undoDeletion())
        #expect(try !model.restore(model.restorePlan(from: Backup.write(sample))))
        #expect(model.backup == nil && model.saveProblem == nil)
        #expect(throws: AppModel.IntentProblem.self) { try model.addRecord(5, category: CategoryEntity(typed: "Market")) }
        // The widgets keep the figures they have, and the waiting reminders stay.
        model.device.isLockOn = true
        model.device.areRemindersOn = true
        model.refresh()
        model.load()
        #expect(model.isLoading && widgets.snapshots.isEmpty)
        #expect(Reminders.Wanted(model) == nil)
        #expect(try Data(contentsOf: files.file) == before)

        files.answer()
        await model.loaded()
        #expect(!model.isLoading && model.ledger == sample)
        #expect(widgets.snapshots.map(\.hidesAmounts) == [true])
        #expect(Reminders.Wanted(model)?.plan?.reminders.isEmpty == false)
        #expect(model.change { $0.put(record) })
        #expect(try Backup.read(Data(contentsOf: files.file), today: clock.today).ledger.recordCount == sample.recordCount + 1)
    }

    /// Siri may be the one that starts the app.
    // covers: FR-INT-001
    @Test func aSpokenRecordWaitsForTheOthers() async throws {
        let files = try SlowFiles(sample), model = start(files)
        let said = Task {
            await model.loaded()
            return try model.addRecord(250, category: CategoryEntity(typed: "Market"))
        }
        files.answer()
        let record = try await said.value
        #expect(model.ledger.transactions == sample.transactions + [record])
    }

    // covers: FR-CAL-002
    @Test func aNewDayInThatMomentIsNoticed() async throws {
        let files = try SlowFiles(sample), model = start(files)
        clock.today = Day("2026-12-30")!
        model.refresh()
        #expect(model.today == clock.today && widgets.snapshots.isEmpty)
        files.answer()
        await model.loaded()
        #expect(widgets.snapshots.map(\.day) == [clock.today])
    }

    /// The phone is unlocked after the file refused and before the app heard of it. Nobody would call again.
    // covers: FR-STO-002
    @Test func anUnlockInThatMomentIsNotMissed() async throws {
        let files = try SlowFiles(sample, lockedAnswers: 1), model = start(files)
        model.refresh()
        files.answer()
        await model.loaded()
        #expect(model.loadProblem == nil && model.ledger == sample)
    }

    // covers: FR-STO-002
    @Test func aLockedPhoneIsStillSaid() async throws {
        let files = try SlowFiles(sample, lockedAnswers: 1), model = start(files)
        files.answer()
        await model.loaded()
        #expect(!model.isLoading && model.loadProblem == .locked && widgets.snapshots.isEmpty)
    }

    /// Pictures and tests open the sample at once, whatever the file does.
    // covers: FR-STO-001
    @Test func theSampleDoesNotWait() async throws {
        let files = try SlowFiles(sample), model = start(files, showsSample: true)
        #expect(!model.isLoading && model.isSample && model.ledger == sample)
        #expect(model.change { $0.put(record) })
        model.refresh()
        #expect(widgets.snapshots.isEmpty)
        model.closeSample()
        #expect(model.isLoading && model.ledger.isEmpty)
        files.answer()
        await model.loaded()
        #expect(!model.isLoading && model.ledger == sample)
    }
}
