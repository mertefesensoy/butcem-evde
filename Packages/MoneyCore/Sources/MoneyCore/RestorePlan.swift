import Foundation

/// What opening a backup would do, before anything is written (FR-BAK-002).
///
/// Restoring merges: a record with the same id is replaced, a new one is added, and nothing is deleted.
/// Settings and the main goal follow the same idea. What was never entered in the file doesn't erase what
/// is here; what differs is listed with its old and new value, and `includesSettings` can leave it out.
public struct RestorePlan: Hashable, Sendable {
    public struct Replacement<Record: Hashable & Sendable>: Hashable, Sendable {
        public let old: Record, new: Record
    }
    public struct Changes<Record: Hashable & Sendable>: Hashable, Sendable {
        public fileprivate(set) var added: [Record] = []
        public fileprivate(set) var replaced: [Replacement<Record>] = []
        public fileprivate(set) var unchanged = 0
        public var isEmpty: Bool { added.isEmpty && replaced.isEmpty }
    }
    /// A figure of the settings or of the main goal that would change.
    public enum SettingChange: Hashable, Sendable {
        case dollarRate(old: Decimal, new: Decimal)
        case assetTarget(old: Decimal, new: Decimal)
        case goalName(old: String, new: String)
        case goalPrice(old: Decimal, new: Decimal)
        case goalMonthlySaving(old: Decimal, new: Decimal)
        case goalSaved(old: Decimal, new: Decimal)
    }

    public let transactions: Changes<LedgerTransaction>
    public let assets: Changes<Asset>
    public let debts: Changes<Debt>
    /// Further goals.
    public let goals: Changes<Goal>
    /// Listed even when `includesSettings` is off, so the screen can show what is being left out.
    public let settings: [SettingChange]
    /// How many damaged fields fell back to a safe value.
    public let repairs: Int
    /// Whether settings and the main goal are restored too.
    public var includesSettings = true

    private let backup: Backup

    public init(_ backup: Backup, into ledger: Ledger) {
        self.backup = backup
        repairs = backup.repairs
        var ledger = ledger
        transactions = RestorePlan.merge(backup.ledger.transactions, into: &ledger.transactions)
        assets = RestorePlan.merge(RestorePlan.keepingLots(backup.ledger.assets, from: ledger.assets), into: &ledger.assets)
        debts = RestorePlan.merge(backup.ledger.debts, into: &ledger.debts)
        goals = RestorePlan.merge(backup.ledger.extraGoals, into: &ledger.extraGoals)
        settings = RestorePlan.mergeSettings(backup, into: &ledger)
    }

    /// Nothing in the file differs from what is here.
    public var changesNothing: Bool {
        transactions.isEmpty && assets.isEmpty && debts.isEmpty && goals.isEmpty && (settings.isEmpty || !includesSettings)
    }

    /// The ledger after restoring. Saving it is one write, so a restore happens entirely or not at all.
    public func applied(to ledger: Ledger) -> Ledger {
        var ledger = ledger
        _ = RestorePlan.merge(backup.ledger.transactions, into: &ledger.transactions)
        _ = RestorePlan.merge(RestorePlan.keepingLots(backup.ledger.assets, from: ledger.assets), into: &ledger.assets)
        _ = RestorePlan.merge(backup.ledger.debts, into: &ledger.debts)
        _ = RestorePlan.merge(backup.ledger.extraGoals, into: &ledger.extraGoals)
        if includesSettings { _ = RestorePlan.mergeSettings(backup, into: &ledger) }
        return ledger
    }

    // MARK: Merging

    private static func merge<Record: Identifiable & Hashable & Sendable>(_ incoming: [Record], into records: inout [Record]) -> Changes<Record> {
        var changes = Changes<Record>()
        var places: [Record.ID: Int] = [:]
        for (i, record) in records.enumerated() where places[record.id] == nil { places[record.id] = i }
        for record in incoming {
            if let i = places[record.id] {
                if records[i] == record {
                    changes.unchanged += 1
                } else {
                    changes.replaced.append(Replacement(old: records[i], new: record))
                    records[i] = record
                }
            } else {
                changes.added.append(record)
                places[record.id] = records.count
                records.append(record)
            }
        }
        return changes
    }

    /// The web version drops the purchases. When the holding itself is the same, the ones here still
    /// explain it, so they are kept.
    private static func keepingLots(_ incoming: [Asset], from current: [Asset]) -> [Asset] {
        let known = Dictionary(current.map { ($0.id, $0) }) { first, _ in first }
        return incoming.map { asset in known[asset.id].map(asset.keepingLots(of:)) ?? asset }
    }

    private static func mergeSettings(_ backup: Backup, into ledger: inout Ledger) -> [SettingChange] {
        guard backup.hasSettings else { return [] }
        var changes: [SettingChange] = []
        let old = ledger.settings, new = backup.ledger.settings
        if new.dollarRate != 0, new.dollarRate != old.dollarRate {
            changes.append(.dollarRate(old: old.dollarRate, new: new.dollarRate))
            ledger.settings.dollarRate = new.dollarRate
        }
        if new.assetTarget != 0, new.assetTarget != old.assetTarget {
            changes.append(.assetTarget(old: old.assetTarget, new: new.assetTarget))
            ledger.settings.assetTarget = new.assetTarget
        }
        // The goal is taken as a whole: one goal's name with another one's price would be neither.
        let was = ledger.goal, goal = backup.ledger.goal
        if goal != Goal(id: Goal.mainID) {
            if goal.name != was.name { changes.append(.goalName(old: was.name, new: goal.name)) }
            if goal.price != was.price { changes.append(.goalPrice(old: was.price, new: goal.price)) }
            if goal.monthlySaving != was.monthlySaving {
                changes.append(.goalMonthlySaving(old: was.monthlySaving, new: goal.monthlySaving))
            }
            if goal.saved != was.saved { changes.append(.goalSaved(old: was.saved, new: goal.saved)) }
            ledger.goal = goal
        }
        return changes
    }
}
