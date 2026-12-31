import Foundation
import Testing
@testable import MoneyCore

/// Files in memory where any call may fail, as on a phone that locks or fills up at the worst moment.
private final class FlakyFiles: FileAccess, @unchecked Sendable {
    var contents: [URL: Data] = [:]
    /// One call in this many fails; none at zero.
    var failures = 0
    var dice: Dice
    init(_ dice: Dice) { self.dice = dice }

    private func mayFail() throws {
        guard failures > 0, dice.int(1...failures) == 1 else { return }
        throw dice.pick([CocoaError(.fileReadNoPermission), CocoaError(.fileWriteOutOfSpace), CocoaError(.fileWriteUnknown)])
    }
    func read(_ file: URL) throws -> Data {
        try mayFail()
        guard let data = contents[file] else { throw CocoaError(.fileReadNoSuchFile) }
        return data
    }
    func write(_ data: Data, to file: URL, protection: FileProtection) throws {
        try mayFail()
        contents[file] = data
    }
    func move(_ file: URL, to target: URL) throws {
        try mayFail()
        guard contents[target] == nil else { throw CocoaError(.fileWriteFileExists) }
        contents[target] = contents.removeValue(forKey: file)
    }
    func names(in folder: URL) throws -> [String] {
        try mayFail()
        return contents.keys.map(\.lastPathComponent).sorted()
    }
    func remove(_ file: URL) throws {
        try mayFail()
        contents[file] = nil
    }
}

// The ledger's file over long, unlucky lives, and undoing.
struct AttackStoreTests {
    private let folder = URL(fileURLWithPath: "/sip", isDirectory: true)

    // Two hundred made-up lives of one file: loading, saving, erasing, setting aside and restarting, in any
    // order, with calls failing at random. Whatever happens, a failed step leaves the file as it was, a
    // successful one leaves what it promised, and nothing that couldn't be read is ever lost.
    // covers: FR-STO-001, FR-STO-003, FR-BAK-004
    @Test(arguments: 1...200)
    func noOrderOfFailuresLosesTheLedger(seed: Int) throws {
        var dice = Dice(seed)
        let files = FlakyFiles(Dice(seed + 1_000))
        var store = LedgerStore(folder: folder, files: files)
        let file = store.file, good = Backup.write(Ledger.random(&dice, today: goldenDay))
        let start: Data? = dice.pick([nil, good, Data(#"{"surum":1,"tx":[{"id":"a","d":"x","tur":"?","kat":"K","not":"","a":"5"}]}"#.utf8),
                                      Data(good.prefix(good.count / 2)), Data(#"{"surum":2}"#.utf8)])
        files.contents[file] = start
        files.failures = dice.pick([0, 2, 4, 10])
        // What must still be somewhere: a file that was damaged in part or as a whole.
        let startsWithRepairs = start.flatMap { try? Backup.read($0, today: goldenDay, isLedgerFile: true) }.map { $0.repairs > 0 } ?? (start != nil)
        var wasErased = false

        for step in 0..<40 {
            let before = files.contents, action = dice.int(0...9)
            do {
                switch action {
                case 0...2:
                    let loaded = try store.load(today: goldenDay)
                    let onDisk = try files.contents[file].map { try Backup.read($0, today: goldenDay, isLedgerFile: true).ledger }
                    #expect(loaded.ledger == onDisk ?? Ledger() && loaded.isNew == (onDisk == nil), "step \(step)")
                    #expect(files.contents == before)
                case 3...6:
                    let ledger = Ledger.random(&dice, today: goldenDay)
                    try store.save(ledger)
                    let saved = try #require(files.contents[file])
                    #expect(try Backup.read(saved, today: goldenDay, isLedgerFile: true).ledger == ledger, "step \(step)")
                case 7:
                    try store.eraseEverything()
                    wasErased = true
                    #expect(files.contents == [file: Backup.write(Ledger())], "step \(step)")
                case 8:
                    let target = try store.setDamagedFileAside(today: goldenDay)
                    #expect(files.contents[file] == nil && files.contents[target] == before[file], "step \(step)")
                default:
                    store = LedgerStore(folder: folder, files: files)
                }
            } catch {
                #expect(files.contents[file] == before[file], "step \(step): a failed step changed the file")
                // Erasing removes the copies before the ledger, so a failed erase may already have removed them.
                if action == 7 { wasErased = true }
            }
            if startsWithRepairs, !wasErased, let start {
                #expect(files.contents.values.contains(start), "step \(step): the damaged file is gone")
            }
        }
    }

    // Deleting any record and undoing it gives the same ledger, in the same order.
    // covers: FR-STO-004
    @Test(arguments: 1...60)
    func undoingADeletionLeavesNoTrace(seed: Int) {
        var dice = Dice(seed)
        let ledger = Ledger.random(&dice, today: goldenDay)
        func check(_ id: String, _ delete: (inout Ledger) -> Ledger.Deletion?) {
            var changed = ledger
            guard let deletion = delete(&changed) else {
                #expect(changed == ledger, "\(id)")
                return
            }
            changed.undo(deletion)
            #expect(changed == ledger, "\(id)")
        }
        for record in ledger.transactions { check(record.id) { $0.deleteTransaction(record.id) } }
        for record in ledger.assets { check(record.id) { $0.deleteAsset(record.id) } }
        for record in ledger.debts { check(record.id) { $0.deleteDebt(record.id) } }
        for record in ledger.extraGoals { check(record.id) { $0.deleteGoal(record.id) } }
        check(Goal.mainID) { $0.deleteGoal(Goal.mainID) }
        check("nobody") { $0.deleteTransaction("nobody") }
    }

    // Brackets inside brackets, a hundred thousand deep: refused, and not a crash of the parser.
    // covers: FR-BAK-004
    @Test func deepNestingIsNoCrash() {
        for (open, close) in [("[", "]"), (#"{"a":"#, "}")] {
            for depth in [600, 100_000] {
                let text = String(repeating: open, count: depth) + "1" + String(repeating: close, count: depth)
                #expect(throws: (any Error).self) { try Backup.read(Data(text.utf8), today: goldenDay) }
                #expect(throws: (any Error).self) { try Backup.read(Data(text.prefix(depth).utf8), today: goldenDay) }
                // The same inside a field that no one knows.
                _ = try? Backup.read(Data((#"{"surum":1,"x":"# + text + "}").utf8), today: goldenDay)
            }
        }
    }
}
