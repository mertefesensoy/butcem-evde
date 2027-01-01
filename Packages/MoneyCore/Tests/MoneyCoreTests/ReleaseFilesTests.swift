import Foundation
import Testing
@testable import MoneyCore

/// A file that a release wrote, and what that release said about it.
struct ReleaseFile: CustomTestStringConvertible, Sendable {
    let release: String, flags: String, name: String
    var testDescription: String { "\(release)/\(name)" }

    private static var folder: URL { Bundle.module.resourceURL!.appendingPathComponent("Fixtures/releases", isDirectory: true) }
    func data() throws -> Data { try Data(contentsOf: ReleaseFile.folder.appendingPathComponent("\(release)/\(name).json")) }
    func lines() throws -> [String] {
        try String(contentsOf: ReleaseFile.folder.appendingPathComponent("\(release)/\(name).txt"), encoding: .utf8)
            .split(separator: "\n").map(String.init)
    }

    /// `releases.txt`, the oldest first.
    static let releases: [(name: String, flags: String)] = {
        let text = (try? String(contentsOf: folder.appendingPathComponent("releases.txt"), encoding: .utf8)) ?? ""
        return text.split(separator: "\n").filter { !$0.hasPrefix("#") }.map { line in
            let parts = line.split(separator: "|", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }
            return (parts[0], parts.count > 2 ? parts[2] : "")
        }
    }()
    static let all: [ReleaseFile] = releases.flatMap { release in
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.appendingPathComponent(release.name).path)) ?? []
        return names.filter { $0.hasSuffix(".json") }.sorted().map {
            ReleaseFile(release: release.name, flags: release.flags, name: String($0.dropLast(5)))
        }
    }
}

/// The owner's permanent rule: every release opens the files of all earlier ones without losing or silently changing
/// anything (ADR-0029). `scripts/releases/samples.sh` proves that the files really come from those releases.
struct ReleaseFilesTests {
    /// Somebody who takes a release away has to change this test too. Only ever add.
    // covers: FR-STO-007
    @Test func noReleaseIsMissing() {
        #expect(ReleaseFile.releases.map(\.name).starts(with: ["build-1", "1.0"]))
        #expect(ReleaseFile.all.map(\.testDescription).starts(with: ["build-1/sample", "1.0/not-chosen", "1.0/sample"]))
        #expect(Set(ReleaseFile.all.map(\.release)) == Set(ReleaseFile.releases.map(\.name)))
    }

    // covers: FR-STO-007
    @Test(arguments: ReleaseFile.all) func opensWithEveryRecordAndTotal(file: ReleaseFile) throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let store = LedgerStore(folder: folder), before = try file.data()
        try before.write(to: store.file)

        let opened = try store.load(today: ReleaseSample.writtenOn)
        #expect(!opened.isNew && opened.repairs == 0)
        try expectTheSame(opened.ledger, as: file)
        // Looking at it changes nothing on the disk.
        #expect(try Data(contentsOf: store.file) == before)

        // The first change writes the whole file again, in today's form.
        try store.save(opened.ledger)
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path) == [LedgerStore.fileName])
        let again = try LedgerStore(folder: folder).load(today: ReleaseSample.writtenOn)
        #expect(again.ledger == opened.ledger && again.repairs == 0)
        try expectTheSame(again.ledger, as: file)
        let lost = ReleaseFilesTests.lost(from: try JSONValue(before), in: try JSONValue(Data(contentsOf: store.file)))
        #expect(lost.isEmpty, "\(lost.prefix(5))")
    }

    /// A backup has the same form, and is opened through another door.
    // covers: FR-STO-007, FR-BAK-001
    @Test(arguments: ReleaseFile.all) func opensAsABackup(file: ReleaseFile) throws {
        let backup = try Backup.read(file.data(), today: ReleaseSample.writtenOn)
        #expect(backup.repairs == 0)
        try expectTheSame(backup.ledger, as: file)
    }

    /// Whoever comes from before money in hand is asked how it starts. Nobody answers for them.
    // covers: FR-STO-007, FR-CSH-003
    @Test func moneyInHandWaitsForAnAnswer() throws {
        let old = ReleaseFile.all.filter { $0.flags.contains("BEFORE_CASH") || $0.name == "not-chosen" }
        #expect(old.count >= 2)
        for file in old {
            var ledger = try Backup.read(file.data(), today: ReleaseSample.writtenOn, isLedgerFile: true).ledger
            for _ in 1...2 {
                #expect(ledger.settings.openingCash == nil && ledger.cashInHand(today: ReleaseSample.writtenOn) == nil, "\(file.testDescription)")
                ledger = try Backup.read(Backup.write(ledger), today: ReleaseSample.writtenOn, isLedgerFile: true).ledger
            }
        }
    }

    /// A field that no line depends on could be lost unnoticed. So each is taken out of the file once, and the
    /// comparison has to see it. It can't see a field that the sample never fills: that isn't in the file. The release
    /// checklist asks for it.
    // covers: FR-STO-007
    @Test(arguments: ReleaseFile.all) func everyStoredFieldIsCompared(file: ReleaseFile) throws {
        let document = try JSONValue(file.data()), then = try file.lines()
        let fields = ReleaseFilesTests.fields(of: document)
        #expect(fields.isSuperset(of: [["tx", "not"], ["as", "lots", "usd"], ["de", "n"], ["ay", "ha"]]))
        for field in fields {
            let cut = try? Backup.read(ReleaseFilesTests.without(field[...], document).data, today: ReleaseSample.writtenOn)
            // Refused, repaired or different. Repaired is enough: the other tests demand that nothing was.
            let isNoticed = cut.map { $0.repairs > 0 || !ReleaseFilesTests.unsaid(then, by: $0.ledger).isEmpty } ?? true
            #expect(isNoticed, "nothing in the list of \(file.testDescription) depends on \(field.joined(separator: "."))")
        }
    }

    /// The lines that this ledger doesn't say.
    private static func unsaid(_ lines: [String], by ledger: Ledger) -> [String] {
        let said = Set(ReleaseSample.lines(ledger))
        return lines.filter { !said.contains($0) }
    }

    /// The path of every key, such as `as`, `lots`, `usd`. All records of a list count as one.
    private static func fields(of value: JSONValue, in path: [String] = []) -> Set<[String]> {
        switch value {
        case .array(let list):
            return list.reduce(into: []) { $0.formUnion(fields(of: $1, in: path)) }
        case .object(let keys):
            return keys.reduce(into: []) { found, entry in
                found.insert(path + [entry.key])
                found.formUnion(fields(of: entry.value, in: path + [entry.key]))
            }
        default:
            return []
        }
    }

    private static func without(_ path: ArraySlice<String>, _ value: JSONValue) -> JSONValue {
        switch value {
        case .array(let list):
            return .array(list.map { without(path, $0) })
        case .object(var keys):
            guard let key = path.first else { return value }
            keys[key] = path.count == 1 ? nil : keys[key].map { without(path.dropFirst(), $0) }
            return .object(keys)
        default:
            return value
        }
    }

    /// Every line the release wrote down has to be said again. Today's version may say more.
    private func expectTheSame(_ ledger: Ledger, as file: ReleaseFile, sourceLocation: SourceLocation = #_sourceLocation) throws {
        let then = try file.lines()
        #expect(then.count > 200, sourceLocation: sourceLocation)
        // A key that is there twice could hide a difference.
        let keys = ReleaseSample.lines(ledger).map { $0.components(separatedBy: " = ")[0] }
        #expect(Set(keys).count == keys.count, sourceLocation: sourceLocation)
        let missing = ReleaseFilesTests.unsaid(then, by: ledger)
        #expect(missing.isEmpty, "\(missing.count) lines differ, such as \(missing.prefix(5))", sourceLocation: sourceLocation)
    }

    /// Every key and value of the old file that the new one doesn't have. New keys are fine.
    private static func lost(from old: JSONValue, in new: JSONValue, at place: String = "") -> [String] {
        switch (old, new) {
        case (.object(let old), .object(let new)):
            return old.sorted { $0.key < $1.key }.flatMap { key, value in
                new[key].map { lost(from: value, in: $0, at: "\(place).\(key)") } ?? ["\(place).\(key) is gone"]
            }
        case (.array(let old), .array(let new)):
            guard old.count == new.count else { return ["\(place) has \(new.count) entries, not \(old.count)"] }
            return zip(old, new).enumerated().flatMap { n, pair in lost(from: pair.0, in: pair.1, at: "\(place)[\(n)]") }
        default:
            return old == new ? [] : ["\(place) was \(old), is \(new)"]
        }
    }
}
