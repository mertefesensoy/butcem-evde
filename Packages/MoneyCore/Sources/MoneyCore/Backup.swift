import Foundation

/// Why a file can't be opened.
public enum BackupProblem: Error, Hashable, Sendable {
    /// Not JSON, or JSON that isn't a backup of this app or of the web version.
    case notABackup
    /// A backup in a format this version doesn't know. The web version refuses it too.
    case unknownVersion
}

/// The JSON file shared with the web version and the demo (FR-BAK-001). Its keys are a contract:
///
/// | Key | Holds | Fields |
/// |-----|-------|--------|
/// | `surum` | the format's version, 1 | |
/// | `tx` | transactions | `id`, `d` day, `tur` kind, `kat` category, `not` note, `a` amount |
/// | `as` | assets | `id`, `k` name, `s` kind, `cur` currency, `q` quantity, `o` average cost, `f` price, `t` dividends, `h` in the goal account, `pd` price day, and ours: `lots` |
/// | `de` | debts | `id`, `k` name, `o` kind, `n` count, `a` monthly, `d` first payment |
/// | `ay` | settings and goals | `id`, `usd` dollar rate, `vh` target per asset, `hk` name, `hf` price, `hm` monthly, `ha` saved |
/// | `ep` | ours, optional: what money in hand was before the first record (ADR-0019) | |
///
/// `lots` is optional: `d` day, `q` quantity, `o` unit price, `usd` rate. The web version drops it, and `ep` too.
/// The entry of `ay` whose id is `genel` holds the settings and the main goal, and comes first, because the demo
/// reads the first one; every other entry is a further goal.
///
/// `ep` isn't in `genel`, because that entry is only written when there are settings or a goal: the web version
/// replaces its own with it, and a backup that has nothing but records would empty them there.
public struct Backup: Hashable, Sendable {
    public let ledger: Ledger
    /// The file has settings and a main goal. Without them a restore leaves the current ones alone.
    public let hasSettings: Bool
    /// How many fields or records were damaged and fell back to a safe value (FR-BAK-004).
    public let repairs: Int

    public static let version = 1

    /// The name a person sees in Files.
    public static func fileName(today: Day) -> String { "Bütçem Evde yedek \(today).json" }

    // MARK: Writing

    /// The whole ledger as a file. Equal ledgers give equal bytes.
    public static func write(_ ledger: Ledger) -> Data {
        var entries: [JSONValue] = []
        // The demo reads the first entry, so a further goal must never be the first one.
        let settings = ledger.settings
        if settings.dollarRate != 0 || settings.assetTarget != 0 || ledger.goal != Goal(id: Goal.mainID) || !ledger.extraGoals.isEmpty {
            entries.append(json(ledger.goal, settings))
        }
        entries += ledger.extraGoals.map { json($0, LedgerSettings()) }
        var fields: [String: JSONValue] = [
            "surum": .number(version), "tx": .array(ledger.transactions.map(json)), "as": .array(ledger.assets.map(json)),
            "de": .array(ledger.debts.map(json)), "ay": .array(entries),
        ]
        if let opening = settings.openingCash { fields["ep"] = .number(opening) }
        return JSONValue.object(fields).data
    }

    private static func short(_ text: String) -> JSONValue { .string(text.limited(to: TextLimit.short)) }

    /// There may be thousands of these and every change writes them all, so they skip the dictionary that the
    /// other records go through. The keys are in alphabetical order, as in the rest of the file.
    private static func json(_ x: LedgerTransaction) -> JSONValue {
        var line: [UInt8] = []
        line.reserveCapacity(192)
        func add(_ key: String, _ text: String) {
            line += key.utf8
            JSONValue.write(text, to: &line)
        }
        line += "{\"a\":".utf8
        line += x.amount.exactText.utf8
        add(",\"d\":", x.day.text)
        add(",\"id\":", x.id)
        add(",\"kat\":", x.category.stored)
        add(",\"not\":", x.note.limited(to: TextLimit.note))
        add(",\"tur\":", x.kind.rawValue)
        line.append(UInt8(ascii: "}"))
        return .written(line)
    }

    private static func json(_ x: Asset) -> JSONValue {
        var fields: [String: JSONValue] = [
            "id": .string(x.id), "k": short(x.name), "s": .string(x.kind.rawValue), "cur": .string(x.currency.rawValue),
            "q": .number(x.quantity), "o": .number(x.averageCost), "f": .number(x.price), "t": .number(x.dividends),
            "h": .bool(x.inGoalAccount), "pd": .string(x.priceDay?.text ?? ""),
        ]
        if !x.lots.isEmpty {
            fields["lots"] = .array(x.lots.map { lot in
                var fields: [String: JSONValue] = ["q": .number(lot.quantity), "o": .number(lot.unitPrice)]
                if let day = lot.day { fields["d"] = .string(day.text) }
                if let rate = lot.rate { fields["usd"] = .number(rate) }
                return .object(fields)
            })
        }
        return .object(fields)
    }

    private static func json(_ x: Debt) -> JSONValue {
        .object(["id": .string(x.id), "k": short(x.name), "o": .string(x.kind.rawValue), "n": .number(x.count),
                 "a": .number(x.monthly), "d": .string(x.firstPayment.text)])
    }

    private static func json(_ x: Goal, _ settings: LedgerSettings) -> JSONValue {
        .object(["id": .string(x.id), "usd": .number(settings.dollarRate), "vh": .number(settings.assetTarget), "hk": short(x.name),
                 "hf": .number(x.price), "hm": .number(x.monthlySaving), "ha": .number(x.saved)])
    }

    // MARK: Reading

    /// Opens a backup. Damaged fields fall back to safe values and are counted.
    ///
    /// The same file always gives the same result: a record without a usable id gets one made from its
    /// contents, so restoring a file twice doesn't add it twice. A day that can't be read becomes `today`,
    /// as in the demo and the web version.
    public static func read(_ data: Data, today: Day) throws(BackupProblem) -> Backup {
        try read(data, today: today, isLedgerFile: false)
    }

    /// `isLedgerFile` is for our own file, which only this app writes. There a missing list or something
    /// that isn't a record means damage: forgiving it would lead to saving a ledger without it.
    static func read(_ data: Data, today: Day, isLedgerFile: Bool) throws(BackupProblem) -> Backup {
        guard let document = try? JSONValue(data), let fields = document.object, case .number(let version)? = fields["surum"],
              let version = Decimal(exact: version) else { throw .notABackup }
        guard version == Decimal(Backup.version) else { throw .unknownVersion }

        var reader = BackupReader(today: today)
        let transactions = reader.records(fields["tx"]), assets = reader.records(fields["as"])
        let debts = reader.records(fields["de"]), entries = reader.records(fields["ay"])
        if isLedgerFile {
            guard reader.repairs == 0, ["tx", "as", "de", "ay"].allSatisfy({ fields[$0] != nil }) else { throw .notABackup }
        }

        var ledger = Ledger()
        ledger.transactions = reader.unique(transactions.map { reader.transaction($0) })
        ledger.assets = reader.unique(assets.map { reader.asset($0) })
        ledger.debts = reader.unique(debts.map { reader.debt($0) })

        var goals: [Goal] = [], hasSettings = false
        for entry in entries {
            // The main one is the first that is called `genel`, wherever it stands.
            if !hasSettings, entry["id"] == .string(Goal.mainID) {
                hasSettings = true
                ledger.goal = reader.goal(entry, id: Goal.mainID)
                ledger.settings = LedgerSettings(dollarRate: reader.notNegative(entry, "usd"), assetTarget: reader.notNegative(entry, "vh"))
            } else {
                // The demo writes `genel` for every entry, so a second one is a further goal that lost its id.
                let isNameless = entry["id"] == .string(Goal.mainID)
                let goal = reader.goal(entry, id: isNameless ? reader.madeUpID(entry) : reader.id(entry))
                if !goal.name.isEmpty || goal.price != 0 || goal.saved != 0 { goals.append(goal) }
            }
        }
        ledger.extraGoals = reader.unique(goals)
        // Without it the person is asked, unless there is no record yet: then it starts at 0, as on a new phone.
        ledger.settings.openingCash = reader.sum(fields, "ep") ?? (ledger.isEmpty ? 0 : nil)
        return Backup(ledger: ledger, hasSettings: hasSettings, repairs: reader.repairs)
    }
}

/// Reads fields and counts what it had to repair.
private struct BackupReader {
    typealias Fields = [String: JSONValue]
    let today: Day
    var repairs = 0
    /// Ids made for records that had none at all.
    private var idsFromNothing: Set<String> = []

    init(today: Day) { self.today = today }

    /// The records of a list. A missing list is empty; anything that isn't a record is left out and counted.
    mutating func records(_ value: JSONValue?) -> [Fields] {
        guard let value else { return [] }
        guard let list = value.array else { repairs += 1; return [] }
        let records = list.compactMap(\.object)
        repairs += list.count - records.count
        return records
    }

    // MARK: Fields

    mutating func number(_ fields: Fields, _ key: String, isRequired: Bool = true) -> Decimal {
        let number: Decimal? = switch fields[key] {
        case nil: isRequired ? nil : 0
        case .number(let text): Decimal(exact: text)
        // The web version also takes a number written as text.
        case .string(let text): Decimal(exact: text.trimmed)
        default: nil
        }
        if number == nil { repairs += 1 }
        return number ?? 0
    }

    /// A rate or a target. Zero when it isn't there; no app can enter one below zero, so that is damage.
    mutating func notNegative(_ fields: Fields, _ key: String) -> Decimal {
        let found = number(fields, key, isRequired: false)
        if found < 0 { repairs += 1 }
        return max(0, found)
    }

    /// A sum that this app wrote, of any sign and larger than what can be typed. Nil when it isn't there, which isn't
    /// damage, or when it can't be read, which is.
    mutating func sum(_ fields: Fields, _ key: String) -> Decimal? {
        switch fields[key] {
        case nil, .null: return nil
        case .number(let text):
            if let sum = Decimal(exact: text, wholeDigits: 30) { return sum }
        default: break
        }
        repairs += 1
        return nil
    }

    /// Empty when missing. Too long is cut and counted.
    mutating func text(_ fields: Fields, _ key: String, limit: Int = TextLimit.short) -> String {
        switch fields[key] {
        case nil, .null: return ""
        case .number(let text): return text
        case .string(let text):
            let limited = text.limited(to: limit)
            if limited != text { repairs += 1 }
            return limited
        default:
            repairs += 1
            return ""
        }
    }

    mutating func name(_ fields: Fields, _ key: String, fallback: String) -> String {
        let before = repairs, name = text(fields, key)
        if !name.isEmpty { return name }
        repairs = before + 1
        return fallback
    }

    /// Nil when it isn't a real day; the caller decides whether that is damage.
    func day(_ fields: Fields, _ key: String) -> Day? {
        if case .string(let text)? = fields[key] { Day(text) } else { nil }
    }
    /// Nil when there is none, which isn't damage, or when it isn't a real day, which is.
    mutating func optionalDay(_ fields: Fields, _ key: String) -> Day? {
        let found = day(fields, key)
        if found == nil, let value = fields[key], value != .string("") { repairs += 1 }
        return found
    }
    mutating func requiredDay(_ fields: Fields, _ key: String) -> Day {
        if let day = day(fields, key) { return day }
        repairs += 1
        return today
    }

    mutating func word<Word: RawRepresentable>(_ fields: Fields, _ key: String, fallback: Word) -> Word where Word.RawValue == String {
        if case .string(let text)? = fields[key], let word = Word(rawValue: text) { return word }
        repairs += 1
        return fallback
    }

    mutating func flag(_ fields: Fields, _ key: String) -> Bool {
        switch fields[key] {
        case nil: return false
        case .bool(let value): return value
        default:
            repairs += 1
            return false
        }
    }

    // MARK: Ids

    /// The web version takes only ids like these.
    static func isValidID(_ text: String) -> Bool {
        (1...60).contains(text.utf8.count) && text.utf8.allSatisfy {
            (48...57).contains($0) || (65...90).contains($0) || (97...122).contains($0) || $0 == UInt8(ascii: "_") || $0 == UInt8(ascii: "-")
        }
    }
    mutating func id(_ fields: Fields) -> String {
        if case .string(let text)? = fields["id"], BackupReader.isValidID(text) { return text }
        repairs += 1
        let id = madeUpID(fields)
        switch fields["id"] {
        case nil, .null, .string(""): idsFromNothing.insert(id)
        default: break
        }
        return id
    }
    /// Made from the contents (64-bit FNV-1a), so the same record always gets the same id.
    func madeUpID(_ fields: Fields) -> String {
        let hash = JSONValue.object(fields).compactText.utf8.reduce(0xCBF2_9CE4_8422_2325 as UInt64) { ($0 ^ UInt64($1)) &* 0x100_0000_01B3 }
        return "r-" + String(hash, radix: 36)
    }

    /// Two records with one id: the same record twice counts once, different ones are both kept. Equal
    /// records that had no id are kept too: they may be two coffees on one day.
    mutating func unique<Record: Identifiable & Hashable & Renamable>(_ records: [Record]) -> [Record] {
        var seen: Set<Record> = [], taken: Set<String> = [], nextNumber: [String: Int] = [:], result: [Record] = []
        for var record in records {
            let isNew = seen.insert(record).inserted, id = record.id
            if taken.contains(id) {
                repairs += 1
                if !isNew, !idsFromNothing.contains(id) { continue }
                var number = nextNumber[id] ?? 2
                while taken.contains(record.id) {
                    record.id = "\(id.prefix(50))-\(number)"
                    number += 1
                }
                nextNumber[id] = number
            }
            taken.insert(record.id)
            result.append(record)
        }
        return result
    }

    // MARK: Records

    mutating func transaction(_ x: Fields) -> LedgerTransaction {
        LedgerTransaction(id: id(x), day: requiredDay(x, "d"), kind: word(x, "tur", fallback: .spending),
                          category: TransactionCategory(stored: name(x, "kat", fallback: BuiltInCategory.other.rawValue)),
                          note: text(x, "not", limit: TextLimit.note), amount: number(x, "a"))
    }

    mutating func asset(_ x: Fields) -> Asset {
        let priceDay = optionalDay(x, "pd")
        var lots: [Lot] = []
        if let list = x["lots"] {
            lots = records(list).map { lot in
                Lot(day: optionalDay(lot, "d"), quantity: number(lot, "q"), unitPrice: number(lot, "o"), rate: notNegative(lot, "usd"))
            }
        }
        let asset = Asset(id: id(x), name: name(x, "k", fallback: "Varlık"), kind: word(x, "s", fallback: .other),
                          currency: word(x, "cur", fallback: .lira), quantity: number(x, "q"), averageCost: number(x, "o"), lots: lots,
                          price: number(x, "f"), priceDay: priceDay, dividends: number(x, "t", isRequired: false),
                          inGoalAccount: flag(x, "h"))
        // The file was changed elsewhere, so the purchases no longer explain it. The rate is unknown again.
        if !lots.isEmpty, asset.lots.isEmpty { repairs += 1 }
        return asset
    }

    mutating func debt(_ x: Fields) -> Debt {
        let before = repairs, count = number(x, "n"), limits = Debt.countRange
        let whole = min(Decimal(limits.upperBound), max(Decimal(limits.lowerBound), count.rounded(0)))
        if repairs == before, whole != count { repairs += 1 }
        return Debt(id: id(x), name: name(x, "k", fallback: "Borç"), kind: word(x, "o", fallback: .other), count: whole.wholeNumber ?? 1,
                    monthly: number(x, "a"), firstPayment: requiredDay(x, "d"))
    }

    mutating func goal(_ x: Fields, id: String) -> Goal {
        Goal(id: id, name: text(x, "hk"), price: number(x, "hf", isRequired: false),
             monthlySaving: number(x, "hm", isRequired: false), saved: number(x, "ha", isRequired: false))
    }
}

/// A record whose id can be replaced while a file is read.
protocol Renamable { var id: String { get set } }
extension LedgerTransaction: Renamable {}
extension Asset: Renamable {}
extension Debt: Renamable {}
extension Goal: Renamable {}
