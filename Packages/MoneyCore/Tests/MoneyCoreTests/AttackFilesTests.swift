import Foundation
import Testing
@testable import MoneyCore

// Files that are cut, changed, in the wrong encoding, large or of an odd shape.
struct AttackFilesTests {
    private let folder = URL(fileURLWithPath: "/ledger", isDirectory: true)

    // A file that was cut off at any byte is refused, never opened with fewer records.
    // covers: FR-STO-001, FR-STO-003, FR-BAK-001
    @Test func aFileCutOffAnywhereIsRefused() throws {
        let whole = Backup.write(.oneOfEach)
        #expect(try Backup.read(whole, today: goldenDay).ledger == .oneOfEach)
        // Without its last line break the file is complete.
        #expect(try Backup.read(whole.prefix(whole.count - 1), today: goldenDay).ledger == .oneOfEach)
        for length in 0..<(whole.count - 1) {
            #expect(throws: BackupProblem.notABackup, "cut after \(length) bytes") { try Backup.read(whole.prefix(length), today: goldenDay) }
        }
        let sample = Backup.write(.sample(today: goldenDay))
        for length in stride(from: 1, to: sample.count - 1, by: 149) {
            let files = MemoryFiles(), store = LedgerStore(folder: folder, files: files), cut = sample.prefix(length)
            files.contents[store.file] = cut
            #expect(throws: StorageProblem.damaged, "cut after \(length) bytes") { try store.load(today: goldenDay) }
            #expect(throws: StorageProblem.damaged) { try store.save(Ledger()) }
            #expect(files.contents[store.file] == cut)
        }
    }

    // Bytes changed at random: nothing crashes, and whatever still opens is stable from then on.
    // covers: FR-BAK-004, FR-STO-001
    @Test func changedBytesNeverCrashAndWhatOpensIsStable() throws {
        var dice = Dice(1), opened = 0
        let whole = Backup.write(.oneOfEach)
        let interesting: [UInt8] = Array("\"\\{}[]:,0123456789-+.eE nul".utf8) + [0, 0xFF, 0xC3, 0xF0]
        for _ in 0..<1_500 {
            var data = whole
            for _ in 0..<dice.int(1...3) { data[dice.int(0...(data.count - 1))] = dice.pick(interesting) }
            guard let backup = try? Backup.read(data, today: goldenDay) else { continue }
            opened += 1
            let again = try Backup.read(Backup.write(backup.ledger), today: day("2030-01-01"))
            #expect(again.ledger == backup.ledger && again.repairs == 0, "\(String(decoding: data, as: UTF8.self))")
            // Every figure can be asked for.
            #expect(!backup.ledger.netWorth(today: goldenDay).amount.isNaN)
            #expect(!WidgetSnapshot(backup.ledger, today: goldenDay).data.isEmpty)
        }
        #expect(opened > 100, "the changes were too rough to test anything")
    }

    // Whole parts taken out, doubled or replaced by another type.
    // covers: FR-BAK-004
    @Test func everyFieldCanBeMissingOrOfAnotherType() throws {
        let document = try #require(try JSONValue(Backup.write(.oneOfEach)).object)
        let others: [JSONValue?] = [nil, .null, .bool(true), .number("7"), .number("-1e17"), .number("1e999"), .string(""), .string("12.345"),
                                    .string("NaN"), .array([]), .array([.null]), .object([:])]
        for list in ["tx", "as", "de", "ay"] {
            let record = try #require(document[list]?.array?.first?.object)
            for key in record.keys.sorted() {
                for other in others {
                    var changedRecord = record, changed = document
                    changedRecord[key] = other
                    changed[list] = .array([.object(changedRecord)])
                    let backup = try Backup.read(JSONValue.object(changed).data, today: goldenDay)
                    #expect(try Backup.read(Backup.write(backup.ledger), today: goldenDay).ledger == backup.ledger, "\(list).\(key)")
                    if list != "ay" { #expect(backup.ledger.recordCount == 3, "\(list).\(key): the record itself is never lost") }
                    #expect(!backup.ledger.netWorth(today: goldenDay).amount.isNaN)
                }
            }
            for other in others {
                var changed = document
                changed[list] = other
                let data = JSONValue.object(changed).data
                _ = try Backup.read(data, today: goldenDay)
                // In our own file a list that is gone means damage.
                if other?.array == nil || other == .array([.null]) {
                    #expect(throws: BackupProblem.notABackup) { try Backup.read(data, today: goldenDay, isLedgerFile: true) }
                }
            }
        }
    }

    // covers: FR-BAK-001
    @Test func onlyUTF8IsOpened() throws {
        let text = String(decoding: Backup.write(.oneOfEach), as: UTF8.self), utf8 = Data(text.utf8)
        let mark = Data([0xEF, 0xBB, 0xBF])
        #expect(try Backup.read(mark + utf8, today: goldenDay).ledger == .oneOfEach)
        let windows = Data(text.replacingOccurrences(of: "\n", with: "\r\n").utf8)
        #expect(try Backup.read(windows, today: goldenDay).ledger == .oneOfEach)
        #expect(try Backup.read(Data("\n\t ".utf8) + utf8 + Data(" \r\n\n".utf8), today: goldenDay).ledger == .oneOfEach)
        let units = Array(text.utf16)
        let littleEndian = Data(units.flatMap { (unit: UInt16) -> [UInt8] in [UInt8(unit & 0xFF), UInt8(unit >> 8)] })
        let bigEndian = Data(units.flatMap { (unit: UInt16) -> [UInt8] in [UInt8(unit >> 8), UInt8(unit & 0xFF)] })
        // "Ş" as Windows writes it for Turkish.
        var turkishWindows = utf8
        let letter = try #require(turkishWindows.range(of: Data("Ş".utf8)))
        turkishWindows.replaceSubrange(letter, with: [0xDE] as [UInt8])
        let wrongOnes: [Data] = [Data([0xFF, 0xFE]) + littleEndian, Data([0xFE, 0xFF]) + bigEndian, littleEndian, bigEndian, turkishWindows,
                                 mark + mark + utf8, utf8 + Data([0]), utf8 + utf8, Data([0]), mark]
        for wrong in wrongOnes {
            #expect(throws: BackupProblem.notABackup) { try Backup.read(wrong, today: goldenDay) }
        }
    }

    // covers: FR-BAK-001
    @Test func unknownVersionsAndFields() throws {
        for version in ["2", "1.5", "-1", "99999", "0", "1.0000001"] {
            #expect(throws: BackupProblem.unknownVersion, "\(version)") { try Backup.read(Data("{\"surum\":\(version)}".utf8), today: goldenDay) }
        }
        for version in ["null", "\"1\"", "[1]", "{}", "1e99"] {
            #expect(throws: BackupProblem.notABackup, "\(version)") { try Backup.read(Data("{\"surum\":\(version)}".utf8), today: goldenDay) }
        }
        // A later version's keys, beside every record and at the top.
        let text = String(decoding: Backup.write(.oneOfEach), as: UTF8.self).replacingOccurrences(of: "\"id\":", with: "\"zz\":[{\"a\":null}],\"id\":")
            .replacingOccurrences(of: "{\n \"as\"", with: "{\n \"new\":{\"x\":[1,2]},\n \"as\"")
        #expect(text.contains("\"new\""))
        let backup = try Backup.read(Data(text.utf8), today: goldenDay)
        #expect(backup.ledger == .oneOfEach && backup.repairs == 0)
    }

    // covers: FR-BAK-001, FR-STO-001
    @Test func aLongHistoryOpens() throws {
        var ledger = Ledger(), dice = Dice(2)
        for i in 0..<8_000 {
            ledger.transactions.append(LedgerTransaction(id: "t\(i)", day: Month(goldenDay).adding(-dice.int(0...400)).day(dice.int(1...31)),
                                                         kind: dice.pick(TransactionKind.allCases), amount: dice.amount(9_000, places: 2)))
        }
        let clock = ContinuousClock(), start = clock.now
        let backup = try Backup.read(Backup.write(ledger), today: goldenDay)
        #expect(backup.ledger == ledger && backup.repairs == 0)
        #expect(RestorePlan(backup, into: ledger).changesNothing)
        #expect(clock.now - start < .seconds(20))
    }

    // Save, restore into any other ledger, save, restore again: the second time changes nothing, nothing that
    // was here is gone, and everything from the file is there.
    // covers: FR-BAK-002, FR-BAK-001
    @Test(arguments: 1...60)
    func restoringTwiceIsRestoringOnce(seed: Int) throws {
        var dice = Dice(seed)
        let theirs = Ledger.random(&dice, today: goldenDay), mine = Ledger.random(&dice, today: goldenDay)
        let data = Backup.write(theirs), backup = try Backup.read(data, today: day("2031-05-05"))
        #expect(backup.ledger == theirs)
        #expect(backup.repairs == 0)
        #expect(Backup.write(backup.ledger) == data)
        #expect(RestorePlan(backup, into: Ledger()).applied(to: Ledger()) == theirs)

        let plan = RestorePlan(backup, into: mine), once = plan.applied(to: mine)
        #expect(once == plan.applied(to: mine))
        #expect(RestorePlan(backup, into: once).changesNothing)
        #expect(RestorePlan(backup, into: once).applied(to: once) == once)
        #expect(try Backup.read(Backup.write(once), today: goldenDay).ledger == once)
        #expect(Set(once.transactions.map(\.id)) == Set(mine.transactions.map(\.id)).union(theirs.transactions.map(\.id)))
        #expect(Set(once.assets.map(\.id)) == Set(mine.assets.map(\.id)).union(theirs.assets.map(\.id)))
        #expect(Set(once.debts.map(\.id)) == Set(mine.debts.map(\.id)).union(theirs.debts.map(\.id)))
        #expect(plan.transactions.added.count + plan.transactions.replaced.count + plan.transactions.unchanged == theirs.transactions.count)
        for record in theirs.transactions { #expect(once.transactions.contains(record)) }
        for record in theirs.debts { #expect(once.debts.contains(record)) }
        // The preview said exactly what happened.
        #expect(plan.changesNothing == (once == mine))
        #expect(once.recordCount == mine.recordCount + plan.transactions.added.count + plan.assets.added.count + plan.debts.added.count)
    }

    // A real folder: what stands in the file's place is never replaced, and a write that can't happen leaves
    // the folder as it was.
    // covers: FR-STO-001, FR-STO-003
    @Test func aWriteThatCannotHappenChangesNothing() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("attack-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = LedgerStore(folder: folder)
        _ = try store.load(today: goldenDay)
        // Another folder where the file should be.
        try FileManager.default.createDirectory(at: store.file.appendingPathComponent("inside"), withIntermediateDirectories: true)
        #expect(throws: StorageProblem.self) { try store.save(.oneOfEach) }
        let other = LedgerStore(folder: folder)
        #expect(throws: StorageProblem.self) { try other.load(today: goldenDay) }
        #expect(throws: StorageProblem.self) { try other.save(.oneOfEach) }
        #expect(try DiskFiles().names(in: folder) == ["ledger.json"])
        #expect(try DiskFiles().names(in: store.file) == ["inside"])
        // A folder that is a file.
        let blocked = LedgerStore(folder: folder.appendingPathComponent("file", isDirectory: true))
        try Data("x".utf8).write(to: folder.appendingPathComponent("file"))
        #expect(throws: StorageProblem.self) {
            _ = try blocked.load(today: goldenDay)
            try blocked.save(.oneOfEach)
        }
        #expect(try Data(contentsOf: folder.appendingPathComponent("file")) == Data("x".utf8))
    }

    // Our figures don't change when the web version's `Double` has held every number in between.
    // covers: FR-BAK-001, FR-NUM-001
    @Test(arguments: 1...40)
    func aTripThroughDoubleKeepsWhatAPersonCanType(seed: Int) throws {
        func web(_ value: JSONValue) -> JSONValue {
            switch value {
            case .number(let text): .number("\(Double(text) ?? 0)")
            case .array(let values): .array(values.map(web))
            case .object(let fields): .object(fields.filter { $0.key != "lots" }.mapValues(web))
            default: value
            }
        }
        var dice = Dice(seed)
        let ledger = Ledger.random(&dice, today: goldenDay)
        let back = try Backup.read(web(try JSONValue(Backup.write(ledger))).data, today: goldenDay)
        #expect(back.repairs == 0)
        // The purchases are gone from the file, and still here on the phone.
        #expect(RestorePlan(back, into: ledger).applied(to: ledger) == ledger)
    }
}
