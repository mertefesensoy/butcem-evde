import Foundation
import Testing
@testable import MoneyCore

/// Files in memory, with a disk that can be full and a phone that can be locked. Each test has its own.
private final class FakeFiles: FileAccess, @unchecked Sendable {
    private(set) var contents: [URL: Data] = [:], protections: [URL: FileProtection] = [:]
    private(set) var writeCount = 0
    var readError: (any Error)?, writeError: (any Error)?, removeError: (any Error)?

    func read(_ file: URL) throws -> Data {
        if let readError { throw readError }
        guard let data = contents[file] else { throw CocoaError(.fileReadNoSuchFile) }
        return data
    }
    func write(_ data: Data, to file: URL, protection: FileProtection) throws {
        writeCount += 1
        if let writeError { throw writeError }
        contents[file] = data
        protections[file] = protection
    }
    func move(_ file: URL, to target: URL) throws {
        guard contents[target] == nil else { throw CocoaError(.fileWriteFileExists) }
        contents[target] = contents.removeValue(forKey: file)
    }
    func names(in folder: URL) throws -> [String] {
        if contents.isEmpty { throw CocoaError(.fileReadNoSuchFile) }
        return names
    }
    func remove(_ file: URL) throws {
        if let removeError { throw removeError }
        contents[file] = nil
    }

    subscript(_ file: URL) -> Data? {
        get { contents[file] }
        set { contents[file] = newValue }
    }
    var names: [String] { contents.keys.map(\.lastPathComponent).sorted() }
}

private extension LedgerStore {
    func open() throws -> LedgerStore {
        _ = try load(today: goldenDay)
        return self
    }
}

struct LedgerStoreTests {
    private let files = FakeFiles()
    private let folder = URL(fileURLWithPath: "/ledger", isDirectory: true)
    private let sample = Ledger.sample(today: goldenDay)
    private func store() -> LedgerStore { LedgerStore(folder: folder, files: files) }

    // covers: FR-STO-001, FR-STO-002
    @Test func aSavedLedgerIsReadBack() throws {
        let first = store()
        let new = try first.load(today: goldenDay)
        #expect(new.isNew && new.ledger == Ledger() && new.repairs == 0)
        #expect(files.names.isEmpty, "looking doesn't write")
        try first.save(sample)
        #expect(files.names == ["ledger.json"])
        #expect(files.protections[first.file] == .complete)
        let again = try store().load(today: goldenDay)
        #expect(!again.isNew && again.ledger == sample)
        try first.save(Ledger())
        #expect(try store().load(today: goldenDay).ledger == Ledger())
    }

    /// Reading may happen beside the screen. Only taking the result over makes the store ready to save.
    // covers: FR-STO-001
    @Test func aReadingAloneAllowsNoSaving() throws {
        try LedgerStore(folder: folder, files: files).open().save(sample)
        let waiting = store(), before = files.writeCount
        let reading = waiting.reader.read(today: goldenDay)
        #expect(throws: StorageProblem.self) { try waiting.save(Ledger()) }
        #expect(files.writeCount == before)
        #expect(try waiting.load(reading).ledger == sample)
        try waiting.save(Ledger())
        #expect(files.writeCount == before + 1)

        files[waiting.file] = Data("bozuk".utf8)
        let damaged = store()
        #expect(throws: StorageProblem.damaged) { try damaged.load(damaged.reader.read(today: goldenDay)) }
        #expect(throws: StorageProblem.damaged) { try damaged.save(sample) }
    }

    // covers: FR-STO-001, FR-STO-003
    @Test(arguments: ["bozuk", "", "{}", #"{"surum":1}"#, #"{"surum":1,"tx":[],"as":[],"de":[]}"#, #"{"surum":1,"tx":7,"as":[],"de":[],"ay":[]}"#,
                      #"{"surum":1,"tx":[7],"as":[],"de":[],"ay":[]}"#])
    func aDamagedFileIsNeverOverwritten(text: String) {
        let store = store(), damaged = Data(text.utf8)
        files[store.file] = damaged
        #expect(throws: StorageProblem.damaged) { try store.load(today: goldenDay) }
        for _ in 0..<3 { #expect(throws: StorageProblem.damaged) { try store.save(sample) } }
        #expect(throws: StorageProblem.damaged) { try store.eraseEverything() }
        #expect(files[store.file] == damaged)
        #expect(files.writeCount == 0)
    }

    // covers: FR-STO-001
    @Test func aNewerFileIsNeverOverwritten() {
        let store = store(), newer = Data(#"{"surum":2}"#.utf8)
        files[store.file] = newer
        #expect(throws: StorageProblem.newerVersion) { try store.load(today: goldenDay) }
        #expect(throws: StorageProblem.newerVersion) { try store.save(sample) }
        #expect(throws: StorageProblem.self) { try store.setDamagedFileAside(today: goldenDay) }
        #expect(files[store.file] == newer)
    }

    // covers: FR-STO-001, FR-STO-002
    @Test func aLockedPhoneIsNotADamagedFile() throws {
        let store = store()
        files[store.file] = Backup.write(sample)
        files.readError = CocoaError(.fileReadNoPermission)
        #expect(throws: StorageProblem.locked) { try store.load(today: goldenDay) }
        // Writing would work now, but nobody knows what it would replace.
        files.readError = nil
        #expect(throws: StorageProblem.locked) { try store.save(Ledger()) }
        #expect(files[store.file] == Backup.write(sample))
        // After unlocking, the same store goes on.
        #expect(try store.load(today: goldenDay).ledger == sample)
        try store.save(Ledger())
    }

    // covers: FR-STO-001
    @Test func savingWithoutLoadingIsRefused() {
        let store = store()
        #expect(throws: StorageProblem.self) { try store.save(sample) }
        #expect(throws: StorageProblem.self) { try store.eraseEverything() }
        #expect(files.writeCount == 0)
    }

    // covers: FR-STO-001
    @Test func aFileThatAppearsLaterIsNotOverwritten() throws {
        let store = store()
        _ = try store.load(today: goldenDay)
        files[store.file] = Backup.write(sample)
        #expect(throws: StorageProblem.self) { try store.save(Ledger()) }
        #expect(files[store.file] == Backup.write(sample))
        let locked = self.store()
        files[locked.file] = nil
        _ = try locked.load(today: goldenDay)
        files.readError = CocoaError(.fileReadNoPermission)
        #expect(throws: StorageProblem.locked) { try locked.save(sample) }
        #expect(files.writeCount == 0)
        files.readError = nil
        try locked.save(sample)
    }

    // covers: FR-STO-001, FR-STO-003
    @Test func aFullDiskKeepsTheLastVersion() throws {
        let store = store()
        _ = try store.load(today: goldenDay)
        try store.save(sample)
        let errors: [any Error] = [CocoaError(.fileWriteOutOfSpace), POSIXError(.ENOSPC), POSIXError(.EDQUOT),
                                   CocoaError(.fileWriteUnknown, userInfo: [NSUnderlyingErrorKey: POSIXError(.ENOSPC)])]
        for error in errors {
            files.writeError = error
            #expect(throws: StorageProblem.full) { try store.save(Ledger()) }
        }
        #expect(files[store.file] == Backup.write(sample))
        files.writeError = CocoaError(.fileWriteNoPermission)
        #expect(throws: StorageProblem.locked) { try store.save(Ledger()) }
        // When there is room again, saving works.
        files.writeError = nil
        try store.save(Ledger())
        #expect(files[store.file] == Backup.write(Ledger()))
    }

    // covers: FR-STO-001, FR-BAK-004
    @Test func theOriginalIsKeptBeforeARepairIsWritten() throws {
        let store = store(), original = Data(#"{"surum":1,"tx":[{"id":"a","d":"2026-12-01","tur":"Gelir","kat":"K","a":"?"}],"as":[],"de":[],"ay":[]}"#.utf8)
        files[store.file] = original
        let loaded = try store.load(today: goldenDay)
        #expect(loaded.repairs == 1)
        #expect(files.names == ["ledger.json"])
        // Without room for the copy, nothing is overwritten either.
        files.writeError = CocoaError(.fileWriteOutOfSpace)
        #expect(throws: StorageProblem.full) { try store.save(loaded.ledger) }
        #expect(files[store.file] == original)
        files.writeError = nil
        try store.save(loaded.ledger)
        try store.save(sample)
        #expect(files.names == ["ledger-before-repair.json", "ledger.json"])
        #expect(files[folder.appendingPathComponent("ledger-before-repair.json", isDirectory: false)] == original)
        // An earlier copy isn't overwritten.
        files[store.file] = original
        let second = self.store()
        _ = try second.load(today: goldenDay)
        try second.save(sample)
        #expect(files.names == ["ledger-before-repair-2.json", "ledger-before-repair.json", "ledger.json"])
        // Deleting everything means the copies too, and makes no new one.
        files[store.file] = original
        let third = self.store()
        _ = try third.load(today: goldenDay)
        files.removeError = CocoaError(.fileWriteNoPermission)
        #expect(throws: StorageProblem.locked) { try third.eraseEverything() }
        #expect(files[third.file] == original, "half done would show records that are gone")
        files.removeError = nil
        try third.eraseEverything()
        #expect(files.names == ["ledger.json"])
        #expect(files[third.file] == Backup.write(Ledger()))
    }

    // covers: FR-STO-003
    @Test func aDamagedFileCanBeSetAsideOnRequest() throws {
        for expected in ["ledger-damaged-2026-12-29.json", "ledger-damaged-2026-12-29-2.json"] {
            let store = store()
            files[store.file] = Data("bozuk".utf8)
            #expect(throws: StorageProblem.damaged) { try store.load(today: goldenDay) }
            let aside = try store.setDamagedFileAside(today: goldenDay)
            #expect(aside.lastPathComponent == expected)
            #expect(files[aside] == Data("bozuk".utf8))
            try store.save(sample)
            #expect(files[store.file] == Backup.write(sample))
            #expect(throws: StorageProblem.self) { try store.setDamagedFileAside(today: goldenDay) }
        }
    }

    // The demo's `testDepo`, on a real disk.
    // covers: FR-STO-001
    @Test func demo_depo() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = LedgerStore(folder: folder)
        var ledger = try store.load(today: goldenDay).ledger
        ledger.put(LedgerTransaction(id: "1", day: goldenDay, category: TransactionCategory(stored: "K"), amount: 5))
        ledger.settings.dollarRate = 40
        try store.save(ledger)
        #expect(try LedgerStore(folder: folder).load(today: goldenDay).ledger == ledger)
        try store.save(ledger)
        try Data("bozuk".utf8).write(to: store.file)
        let other = LedgerStore(folder: folder)
        #expect(throws: StorageProblem.damaged) { try other.load(today: goldenDay) }
        #expect(throws: StorageProblem.damaged) { try other.save(Ledger()) }
        #expect(try String(contentsOf: store.file, encoding: .utf8) == "bozuk")
        // Setting aside twice on one day, with the system's own errors.
        #expect(try other.setDamagedFileAside(today: goldenDay).lastPathComponent == "ledger-damaged-2026-12-29.json")
        try Data("bozuk 2".utf8).write(to: store.file)
        #expect(throws: StorageProblem.damaged) { try other.load(today: goldenDay) }
        #expect(try other.setDamagedFileAside(today: goldenDay).lastPathComponent == "ledger-damaged-2026-12-29-2.json")
        #expect(try DiskFiles().names(in: folder).count == 2)
        try other.save(ledger)
        try other.eraseEverything()
        #expect(try DiskFiles().names(in: folder) == ["ledger.json"])
    }

    // A phone on which nothing was ever saved.
    @Test func erasingNothingWorks() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = LedgerStore(folder: folder)
        _ = try store.load(today: goldenDay)
        try store.eraseEverything()
        #expect(try LedgerStore(folder: folder).load(today: goldenDay).ledger == Ledger())
    }

    // covers: FR-STO-002
    @Test func systemErrorsAreToldApart() {
        #expect(StorageProblem(CocoaError(.fileReadNoPermission)) == .locked)
        #expect(StorageProblem(POSIXError(.EPERM)) == .locked)
        #expect(StorageProblem(CocoaError(.fileWriteOutOfSpace)) == .full)
        #expect(FileFailure(CocoaError(.fileNoSuchFile)) == .missing)
        #expect(FileFailure(POSIXError(.ENOENT)) == .missing)
        #expect(FileFailure(CocoaError(.fileReadCorruptFile)) == .other)
        #expect(FileFailure(CocoaError(.fileReadUnknown, userInfo: [NSUnderlyingErrorKey: POSIXError(.EPERM)])) == .locked)
        guard case .other(let text) = StorageProblem(CocoaError(.fileReadUnknown)) else { Issue.record("not other"); return }
        #expect(!text.isEmpty)
    }

    #if canImport(Darwin)
    // covers: FR-STO-002
    @Test func theProtectionClassesAreNamed() {
        #expect(DiskFiles.options(.complete) == [.atomic, .completeFileProtection])
        #expect(DiskFiles.options(.untilFirstUnlock) == [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
    #endif

    // FR-SEC-003 is about the whole app; this is the core's share of it.
    // covers: FR-SEC-003
    @Test func theCoreHasNoNetworkCode() throws {
        let sources = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/MoneyCore")
        let names = try FileManager.default.contentsOfDirectory(atPath: sources.path).filter { $0.hasSuffix(".swift") }
        #expect(names.count > 10)
        for name in names {
            let text = try String(contentsOf: sources.appendingPathComponent(name), encoding: .utf8)
            // In two parts, because scripts/ci/check-no-network.mjs looks for the whole words in this file too.
            for word in ["URL" + "Session", "URL" + "Request", "Foundation" + "Networking", "http"] { #expect(!text.contains(word), "\(name) mentions \(word)") }
            let imports = text.split(separator: "\n").filter { $0.hasPrefix("import ") }
            #expect(imports.allSatisfy { $0 == "import Foundation" }, "\(name) imports something else")
        }
    }
}

struct WidgetSnapshotTests {
    private let sample = Ledger.sample(today: goldenDay)

    // covers: FR-STO-002
    @Test func itHoldsWhatWidgetsNeed() {
        let snapshot = WidgetSnapshot(sample, today: goldenDay)
        #expect(snapshot.netWorth(on: goldenDay) == 214_400)
        #expect(snapshot.goalName == "Örnek araç")
        #expect(turkish.progress(snapshot.goalLevel) == "%43,9")
        #expect(snapshot.goalRemaining == 504_700)
        #expect(snapshot.nextPayments(on: goldenDay) == sample.payments(after: goldenDay, through: snapshot.lastDay))
        #expect(!snapshot.isEmpty && snapshot.isGoalSet && !snapshot.hidesAmounts)
        let none = WidgetSnapshot(Ledger(), today: goldenDay)
        #expect(none.isEmpty && !none.isGoalSet && none.nextPayments(on: goldenDay).isEmpty && none.netWorth(on: goldenDay) == 0)
    }

    // The cut must neither fill the lake early nor change the percentage.
    // covers: FR-LAK-003
    @Test func theWidgetsLevelReadsAsInTheApp() {
        for saved in ["999999.99", "1000000", "439500", "439499.999999", "0.01", "0", "1500000"] {
            var ledger = Ledger()
            ledger.goal = Goal(name: "H", price: 1_000_000, saved: n(saved))
            let level = WidgetSnapshot(ledger, today: goldenDay).goalLevel
            #expect(level.isFull == ledger.goalProgress.level.isFull)
            #expect(turkish.progress(level) == turkish.progress(ledger.goalProgress.level))
        }
    }

    // On every day the widget must agree with the app, though the app wasn't opened.
    // covers: FR-STO-002
    @Test func itFollowsTheCalendar() {
        let snapshot = WidgetSnapshot(sample, today: goldenDay)
        for offset in 0...WidgetSnapshot.dayCount {
            let day = goldenDay.adding(days: offset)
            #expect(snapshot.netWorth(on: day) == sample.netWorth(today: day).amount)
            #expect(snapshot.nextPayments(on: day).first == sample.payments(after: day, through: snapshot.lastDay).first)
        }
    }

    // covers: FR-STO-002, FR-NUM-001
    @Test func itSurvivesTheFile() throws {
        let files = FakeFiles(), folder = URL(fileURLWithPath: "/shared", isDirectory: true)
        var ledger = sample
        ledger.goal.saved = n("0.30000000000000004")
        let snapshot = WidgetSnapshot(ledger, today: goldenDay)
        #expect(WidgetSnapshot.read(from: folder, files: files) == nil)
        try snapshot.write(to: folder, files: files)
        #expect(WidgetSnapshot.read(from: folder, files: files) == snapshot)
        let file = folder.appendingPathComponent(WidgetSnapshot.fileName, isDirectory: false)
        #expect(files.protections[file] == .untilFirstUnlock)
        // Nothing about records or assets.
        let text = String(decoding: try #require(files[file]), as: UTF8.self)
        for secret in ["Örnek Hisse A", "Market", "sample-1"] { #expect(!text.contains(secret)) }
        for damaged in ["", "{}", text.replacingOccurrences(of: #""version":1"#, with: #""version":2"#),
                        text.replacingOccurrences(of: #""day":"2"#, with: #""day":"x"#)] {
            files[file] = Data(damaged.utf8)
            #expect(WidgetSnapshot.read(from: folder, files: files) == nil)
        }
        files.writeError = POSIXError(.ENOSPC)
        #expect(throws: StorageProblem.full) { try snapshot.write(to: folder, files: files) }
    }

    // covers: FR-STO-002, FR-AST-003
    @Test func aMissingDollarRateIsSaid() {
        var ledger = sample
        #expect(!WidgetSnapshot(ledger, today: goldenDay).isDollarRateMissing)
        ledger.settings.dollarRate = 0
        for hidden in [false, true] {
            let snapshot = WidgetSnapshot(ledger, today: goldenDay, hidesAmounts: hidden)
            #expect(snapshot.isDollarRateMissing)
            #expect(WidgetSnapshot(data: snapshot.data) == snapshot)
        }
        ledger.deleteAsset(sample.assets[4].id)
        #expect(!WidgetSnapshot(ledger, today: goldenDay).isDollarRateMissing, "nobody needs the rate then")
    }

    // With the app's lock on, the file itself holds no amount and no name.
    // covers: FR-STO-002
    @Test func hiddenAmountsAreNotInTheFile() throws {
        let snapshot = WidgetSnapshot(sample, today: goldenDay, hidesAmounts: true)
        #expect(snapshot.netWorth(on: goldenDay) == nil && snapshot.goalRemaining == nil)
        #expect(turkish.progress(snapshot.goalLevel) == "%43,9")
        #expect(snapshot.nextPayments(on: goldenDay).count == 6)
        #expect(snapshot.nextPayments(on: goldenDay).first?.day.text == "2027-01-10")
        #expect(WidgetSnapshot(data: snapshot.data) == snapshot)
        let text = String(decoding: snapshot.data, as: UTF8.self)
        for secret in ["Örnek", "Telefon", "284500", "900000", "395300", "2400", "sample"] { #expect(!text.contains(secret)) }
    }
}
