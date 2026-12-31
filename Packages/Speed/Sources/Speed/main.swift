import Foundation
import MoneyCore

// How long the core needs with many records. It prints the median of several rounds and judges nothing: a shared
// machine is too uneven for a limit in a test. The numbers are only good for comparing two versions on one machine.

let today = Day("2026-12-29")!

/// Records spread evenly over the ten years before today, in every kind and in 40 categories, 25 of them typed.
@MainActor func ledger(records: Int) -> Ledger {
    var ledger = Ledger.sample(today: today)
    let kinds: [TransactionKind] = [.spending, .spending, .spending, .spending, .income, .investment, .transfer]
    let words = BuiltInCategory.allCases.prefix(15).map { TransactionCategory($0) } + (1...25).map { TransactionCategory(stored: "Kendi \($0)") }
    ledger.transactions = (0..<records).map { i in
        LedgerTransaction(id: "record-\(i)", day: today.adding(days: -(i * 3650 / records)), kind: kinds[i % kinds.count],
                          category: words[i * 7 % words.count], note: i % 3 == 0 ? "Not \(i)" : "",
                          amount: Decimal(100 + i * 37 % 90_000) / 100)
    }
    return ledger
}

/// The result goes here, so that the compiler can't leave the work out.
var kept = 0

@MainActor func median(_ rounds: Int = 15, _ work: () throws -> Int) rethrows -> Double {
    let clock = ContinuousClock()
    var times: [Double] = []
    for _ in 0..<rounds {
        let time = try clock.measure { kept &+= try work() }
        times.append(Double(time.components.attoseconds) / 1e15 + Double(time.components.seconds) * 1e3)
    }
    return times.sorted()[rounds / 2]
}

/// A store saves only after it has loaded.
@MainActor func openedStore() throws -> LedgerStore {
    let store = LedgerStore(folder: folder)
    _ = try store.load(today: today)
    return store
}

@MainActor func line(_ name: String, _ values: [Double]) {
    let cells = values.map { String(format: "%10.3f", $0) }.joined(separator: " |")
    print("| \(name.padding(toLength: 46, withPad: " ", startingAt: 0)) |\(cells) |")
}

let sizes = [139, 1_000, 10_000, 50_000]
let ledgers = sizes.map(ledger(records:))
let folder = FileManager.default.temporaryDirectory.appendingPathComponent("speed-\(UUID().uuidString)")
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

print("Median in milliseconds, release build. Records: \(sizes.map(String.init).joined(separator: ", "))")
line("Every digit in Yeni kayıt: suggestedCategories", ledgers.map { l in median { l.suggestedCategories(for: .spending).count } })
line("A month's page: months + 4 × categories", ledgers.map { l in median {
    l.months(today: today).count + [[TransactionKind.spending], [.income], [.investment], TransactionKind.uncounted]
        .map { l.categories(in: Month(today), kinds: $0).count }.reduce(0, +)
} })
line("  the same, with only that month added up", ledgers.map { l in median {
    (l.summary(of: Month(today)).hasRecords ? 1 : 0) + [[TransactionKind.spending], [.income], [.investment], TransactionKind.uncounted]
        .map { l.categories(in: Month(today), kinds: $0).count }.reduce(0, +)
} })
line("Aylar: monthsToList", ledgers.map { l in median { l.monthsToList(today: today).count } })
line("Özet: this month, twelve months, years", ledgers.map { l in median {
    (l.thisMonth(today: today).hasRecords ? 1 : 0) + l.lastTwelveMonths(today: today).count + l.years(today: today).count
} })
line("  the same, added up once", ledgers.map { l in median {
    let months = l.months(today: today)
    return (months.thisMonth(today: today).hasRecords ? 1 : 0) + months.lastTwelve(today: today).count + months.lastTwoYears.count
} })
line("Özet: net worth", ledgers.map { l in median { l.netWorth(today: today).parts.count } })
line("Hedef: goal progress", ledgers.map { l in median { l.extraGoalProgress.count + l.goalAccount.holdings.count } })
line("The widgets' snapshot", ledgers.map { l in median { WidgetSnapshot(l, today: today).hashValue } })
line("Saving: the whole file is written", try ledgers.map { l in
    let store = try openedStore()
    return try median(7) { try store.save(l); return 1 }
})
line("  of that, the text without the disk", ledgers.map { l in median(7) { Backup.write(l).count } })
line("  of that, only the amounts", ledgers.map { l in median(7) { l.transactions.reduce(0) { $0 + $1.amount.exactText.utf8.count } } })
line("  of that, only the days", ledgers.map { l in median(7) { l.transactions.reduce(0) { $0 + $1.day.text.utf8.count } } })
line("Starting the app: the file is read", try ledgers.map { l in
    let store = try openedStore()
    try store.save(l)
    return try median(7) { try store.load(today: today).ledger.recordCount }
})
line("Restoring: a backup is read and compared", try ledgers.map { l in
    let data = Backup.write(l)
    return try median(7) { RestorePlan(try Backup.read(data, today: today), into: l).applied(to: l).recordCount }
})
print("File size in KB: \(ledgers.map { String(Backup.write($0).count / 1024) }.joined(separator: ", "))")
try? FileManager.default.removeItem(at: folder)
