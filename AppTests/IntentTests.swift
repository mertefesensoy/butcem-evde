import Foundation
import MoneyCore
import Testing
@testable import Sip

/// What "250 lira market ekle" leads to. Siri itself can't be tested here.
@MainActor
struct IntentTests {
    private let today = Day(year: 2026, month: 12, day: 29)!

    private func model(showsSample: Bool = false) -> AppModel {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        return AppModel(store: LedgerStore(folder: folder), defaults: UserDefaults(suiteName: UUID().uuidString)!,
                        showsSample: showsSample, clock: { today }, publish: { _ in true })
    }

    // covers: FR-INT-001
    @Test func aSpokenCategoryBecomesTheStoredOne() throws {
        let model = model()
        let record = try model.addRecord(250, category: CategoryEntity(typed: BuiltInCategory.groceries.label), kind: .spending)
        #expect(record.category == TransactionCategory(.groceries))
        #expect(model.ledger.transactions == [record])
        #expect(record.day == today && record.amount == 250 && record.kind == .spending)
    }

    // covers: FR-INT-001
    @Test func anUnknownWordStaysAsItWasSaid() throws {
        let record = try model().addRecord(40, category: CategoryEntity(typed: "Kedi maması"), kind: .spending)
        #expect(record.category.stored == "Kedi maması")
    }

    /// The sample is only looked at: a record that someone dictates is their own.
    // covers: FR-INT-001
    @Test func itNeverLandsInTheSample() throws {
        let model = model(showsSample: true)
        let record = try model.addRecord(250, category: CategoryEntity(TransactionCategory(.rent)), kind: .spending)
        #expect(!model.isSample)
        #expect(model.ledger.transactions == [record])
    }

    /// The person said 0.1, not 0.1000000000000000055.
    // covers: FR-INT-001
    @Test func aSpokenNumberStaysExact() {
        #expect(AddRecordIntent.exact(0.1) == Decimal(string: "0.1"))
        #expect(AddRecordIntent.exact(250) == Decimal(250))
        #expect(AddRecordIntent.exact(1_250_000.5) == Decimal(string: "1250000.5"))
        let wrong: [Double] = [0, -5, 1e16, .infinity, .nan]
        #expect(wrong.allSatisfy { AddRecordIntent.exact($0) == nil })
    }
}
