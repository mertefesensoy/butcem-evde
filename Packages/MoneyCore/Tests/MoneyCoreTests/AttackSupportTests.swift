import Foundation
import Testing
@testable import MoneyCore

// What the `Attack…Tests` files share: chance with a fixed seed, made-up ledgers, and files in memory.

/// SplitMix64. The same seed gives the same ledger on every machine.
struct Dice {
    private var state: UInt64
    init(_ seed: Int) { state = UInt64(seed) }

    private mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
    mutating func int(_ range: ClosedRange<Int>) -> Int { range.lowerBound + Int(next() % UInt64(range.count)) }
    mutating func pick<T>(_ list: [T]) -> T { list[int(0...(list.count - 1))] }
    /// Zero to `whole`, with this many digits after the point.
    mutating func amount(_ whole: Int, places: Int) -> Decimal {
        var text = "\(int(0...whole)).0"
        if places > 0 {
            text.removeLast()
            for _ in 0..<places { text += "\(int(0...9))" }
        }
        return n(text)
    }
}

extension Ledger {
    /// A ledger as a person could have made it with the forms, for the days around `today`.
    static func random(_ dice: inout Dice, today: Day) -> Ledger {
        var ledger = Ledger()
        let now = Month(today)
        for i in 0..<dice.int(0...25) {
            let day = now.adding(dice.int(-30...3)).day(dice.int(1...31))
            let words = ["Market", "Kira", "Maaş", "Kahve & \"çay\"", "Diğer", "a\\b", "satır\nsonu"]
            ledger.transactions.append(LedgerTransaction(
                id: "t\(i)", day: day, kind: dice.pick(TransactionKind.allCases), category: TransactionCategory(stored: dice.pick(words)),
                note: dice.pick(["", "not", "😀 ş\t", "\u{1}"]), amount: dice.amount(90_000, places: 2)))
        }
        for i in 0..<dice.int(0...6) {
            var edit = AssetEdit(inGoalAccount: dice.int(0...3) == 0)
            edit.name = "Varlık \(i)"
            edit.kind = dice.pick(AssetKind.allCases)
            edit.currency = dice.pick(Currency.allCases)
            edit.quantity = dice.amount(5_000, places: dice.pick([0, 2, 8]))
            edit.averageCost = dice.amount(900, places: 4)
            edit.price = dice.amount(900, places: 4)
            edit.dividends = dice.amount(900, places: 2)
            edit.purchaseRate = dice.int(0...3) == 0 ? nil : 1 + dice.amount(45, places: 4)
            var asset = Asset(edit, id: "a\(i)", today: today)
            for _ in 0..<dice.int(0...3) where edit.kind != .cash {
                asset = asset.adding(Lot(day: today, quantity: dice.amount(500, places: 8), unitPrice: dice.amount(900, places: 4),
                                         rate: 1 + dice.amount(45, places: 4)))
            }
            ledger.assets.append(asset)
        }
        for i in 0..<dice.int(0...5) {
            let count = dice.pick([1, 2, 3, 9, 24, 600]), first = now.adding(dice.int(-min(count, 40)...3)).day(dice.pick([1, 10, 28, 29, 30, 31]))
            ledger.debts.append(Debt(id: "d\(i)", name: dice.pick(["Telefon", "Kredi", "Eşya"]), kind: dice.pick(DebtKind.allCases), count: count,
                                     monthly: dice.amount(9_000, places: 2), firstPayment: first))
        }
        // Nil only where there are records: a file without any starts at 0.
        let opening = ledger.isEmpty ? 0 : dice.pick([nil, 0, dice.amount(90_000, places: 2), -dice.amount(900_000, places: 2)] as [Decimal?])
        ledger.settings = LedgerSettings(dollarRate: dice.pick([0, 40, n("41.2575")]), assetTarget: dice.pick([0, 100_000]), openingCash: opening)
        ledger.goal = Goal(id: Goal.mainID, name: dice.pick(["", "Araç"]), price: dice.pick([0, n("0.01"), 900_000]),
                           monthlySaving: dice.amount(12_000, places: 2), saved: dice.amount(400_000, places: 2))
        for i in 0..<dice.int(0...2) {
            ledger.extraGoals.append(Goal(id: "g\(i)", name: "Hedef \(i)", price: 1 + dice.amount(90_000, places: 2),
                                          monthlySaving: dice.amount(900, places: 0), saved: dice.amount(90_000, places: 2)))
        }
        return ledger
    }

    /// One of everything, short enough to be cut at every byte.
    static var oneOfEach: Ledger {
        var ledger = Ledger()
        ledger.transactions = [LedgerTransaction(id: "t", day: goldenDay, category: TransactionCategory(stored: "Çay 😀"), note: "a\"\\\n", amount: n("12.5"))]
        ledger.assets = [Asset(id: "a", name: "Ş", kind: .crypto, currency: .dollar, quantity: 3, averageCost: 2,
                               lots: [Lot(day: goldenDay, quantity: 1, unitPrice: 2, rate: 30), Lot(day: nil, quantity: 2, unitPrice: 2, rate: 31)],
                               price: n("0.00000019"), priceDay: goldenDay)]
        ledger.debts = [Debt(id: "d", name: "T", count: 6, monthly: n("99.9"), firstPayment: goldenDay)]
        ledger.settings.dollarRate = 40
        ledger.goal = Goal(name: "Ev", price: 5, monthlySaving: 1, saved: 2)
        ledger.extraGoals = [Goal(id: "g", name: "Tatil", price: 3)]
        return ledger
    }
}

/// Files in memory. Each test makes its own.
final class MemoryFiles: FileAccess, @unchecked Sendable {
    var contents: [URL: Data] = [:]
    var writeError: (any Error)?

    func read(_ file: URL) throws -> Data {
        guard let data = contents[file] else { throw CocoaError(.fileReadNoSuchFile) }
        return data
    }
    func write(_ data: Data, to file: URL, protection: FileProtection) throws {
        if let writeError { throw writeError }
        contents[file] = data
    }
    func move(_ file: URL, to target: URL) throws {
        guard contents[target] == nil else { throw CocoaError(.fileWriteFileExists) }
        contents[target] = contents.removeValue(forKey: file)
    }
    func names(in folder: URL) throws -> [String] { contents.keys.map(\.lastPathComponent).sorted() }
    func remove(_ file: URL) throws { contents[file] = nil }
}

struct AttackSupportTests {
    // The seed fixes the ledger, so a failure can be repeated.
    @Test func theSameSeedGivesTheSameLedger() {
        var first = Dice(7), second = Dice(7), other = Dice(8)
        let ledger = Ledger.random(&first, today: goldenDay)
        #expect(ledger == Ledger.random(&second, today: goldenDay))
        #expect(ledger != Ledger.random(&other, today: goldenDay))
    }
}
