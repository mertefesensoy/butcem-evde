import Foundation
import MoneyCore
import Testing
@testable import Sip

/// The same rule as in MoneyCore's `ReleaseFilesTests`, through the app's own start: somebody updates the app and opens
/// it (ADR-0029). The files were written by each release's code.
@MainActor
struct ReleaseFilesTests {
    nonisolated private static let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Packages/MoneyCore/Tests/MoneyCoreTests/Fixtures/releases", isDirectory: true)
    /// `build-1/sample` and so on.
    nonisolated private static let files: [String] = ((try? FileManager.default.subpathsOfDirectory(atPath: folder.path)) ?? [])
        .filter { $0.hasSuffix(".json") }.map { String($0.dropLast(5)) }.sorted()

    // covers: FR-STO-007
    @Test func thereAreFiles() { #expect(Self.files.contains("build-1/sample") && Self.files.contains("1.0/sample")) }

    // covers: FR-STO-007
    @Test(arguments: files) func anUpdateKeepsEverything(file: String) async throws {
        let before = try Data(contentsOf: Self.folder.appendingPathComponent(file + ".json"))
        let said = try String(contentsOf: Self.folder.appendingPathComponent(file + ".txt"), encoding: .utf8).split(separator: "\n")
        let home = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: home) }
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        let store = LedgerStore(folder: home), day = Day("2026-12-29")!
        let place = store.file
        try before.write(to: place)

        let model = AppModel(store: store, defaults: UserDefaults(suiteName: UUID().uuidString)!, language: .turkish,
                             clock: { day }, publish: { _ in true })
        await model.loaded()
        #expect(model.loadProblem == nil && model.repairs == 0)
        let opened = model.ledger
        #expect(said.contains("transactions = \(opened.transactions.count)"))
        #expect(said.contains("assets = \(opened.assets.count)") && said.contains("debts = \(opened.debts.count)"))
        #expect(said.contains("on \(day): net worth = \(opened.netWorth(today: day).amount)"))
        // The app was started and looked at, and nothing was written.
        #expect(try Data(contentsOf: place) == before)

        let record = LedgerTransaction(id: "after-the-update", day: day, amount: 5)
        #expect(model.change { $0.put(record) })
        let saved = try Backup.read(Data(contentsOf: place), today: day).ledger
        #expect(saved.transactions.filter { $0.id != record.id } == opened.transactions)
        #expect(saved.assets == opened.assets && saved.debts == opened.debts && saved.settings == opened.settings)
        #expect(saved.goal == opened.goal && saved.extraGoals == opened.extraGoals)
    }
}
