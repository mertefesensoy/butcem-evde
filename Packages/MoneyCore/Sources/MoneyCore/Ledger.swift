import Foundation

/// One movement of money, always in lira.
///
/// Not called `Transaction`, because SwiftUI has a type of that name and every screen would have to say
/// which one it means.
public struct LedgerTransaction: Identifiable, Hashable, Sendable {
    public var id: String
    public var day: Day
    public var kind: TransactionKind
    public var category: TransactionCategory
    public var note: String
    public var amount: Decimal
    public var month: Month { Month(day) }

    public init(id: String = Ledger.newID(), day: Day, kind: TransactionKind = .spending,
                category: TransactionCategory = .other, note: String = "", amount: Decimal = 0) {
        self.id = id
        self.day = day
        self.kind = kind
        self.category = category
        self.note = note.limited(to: TextLimit.note)
        self.amount = amount
    }
}

/// A purchase paid in instalments, or a loan.
public struct Debt: Identifiable, Hashable, Sendable {
    /// How many instalments a plan may have.
    public static let countRange = 1...600

    public var id: String
    public var name: String
    public var kind: DebtKind
    public private(set) var count: Int
    /// One instalment, in lira.
    public var monthly: Decimal
    public var firstPayment: Day

    /// A count outside 1 to 600 is brought to the nearest end.
    public init(id: String = Ledger.newID(), name: String, kind: DebtKind = .card, count: Int, monthly: Decimal, firstPayment: Day) {
        self.id = id
        self.name = name.limited(to: TextLimit.short)
        self.kind = kind
        self.count = min(max(count, Debt.countRange.lowerBound), Debt.countRange.upperBound)
        self.monthly = monthly
        self.firstPayment = firstPayment
    }
}

/// Something to save for.
public struct Goal: Identifiable, Hashable, Sendable {
    /// The main goal's id in the backup. The web version reads only this one.
    public static let mainID = "genel"

    public var id: String
    public var name: String
    /// In lira. Zero means that no goal has been set.
    public var price: Decimal
    public var monthlySaving: Decimal
    /// What the person already has towards it. It isn't part of net worth.
    public var saved: Decimal

    public init(id: String = Ledger.newID(), name: String = "", price: Decimal = 0, monthlySaving: Decimal = 0, saved: Decimal = 0) {
        self.id = id
        self.name = name.limited(to: TextLimit.short)
        self.price = price
        self.monthlySaving = monthlySaving
        self.saved = saved
    }
}

/// Figures that belong to the ledger and travel in the backup. Not called `Settings`, which SwiftUI uses.
/// What belongs to the phone (lock, sound, reminders) isn't here.
public struct LedgerSettings: Hashable, Sendable {
    /// Today's price of a dollar in lira. Zero means that it hasn't been entered.
    public var dollarRate: Decimal
    /// The amount each asset is measured against. Zero means that there is none.
    public var assetTarget: Decimal
    /// What money in hand was before the first record (ADR-0019). Usually below zero in the middle of things,
    /// because it is worked out backwards from what the person says they have. Nil in a ledger from before there
    /// was such a figure, until the person has chosen how it starts: then net worth is what it always was.
    public var openingCash: Decimal?

    public init(dollarRate: Decimal = 0, assetTarget: Decimal = 0, openingCash: Decimal? = 0) {
        self.dollarRate = dollarRate
        self.assetTarget = assetTarget
        self.openingCash = openingCash
    }
}

/// Everything a person has recorded.
public struct Ledger: Hashable, Sendable {
    public var transactions: [LedgerTransaction] = []
    public var assets: [Asset] = []
    public var debts: [Debt] = []
    public var settings = LedgerSettings()
    /// The main goal. Its id is always `Goal.mainID`.
    public var goal = Goal(id: Goal.mainID) { didSet { goal.id = Goal.mainID } }
    public var extraGoals: [Goal] = []

    public init() {}

    /// No transaction, asset or debt yet, and no money in hand either: the start screen.
    public var isEmpty: Bool { transactions.isEmpty && assets.isEmpty && debts.isEmpty && (settings.openingCash ?? 0) == 0 }
    public var recordCount: Int { transactions.count + assets.count + debts.count }

    public static func newID() -> String { UUID().uuidString }
}

// MARK: - Changing records

extension Ledger {
    /// Replaces the record with the same id, or adds it at the end.
    public mutating func put(_ transaction: LedgerTransaction) { transactions.put(transaction) }
    public mutating func put(_ asset: Asset) { assets.put(asset) }
    public mutating func put(_ debt: Debt) { debts.put(debt) }
    /// The main goal is recognised by its id.
    public mutating func put(_ goal: Goal) {
        if goal.id == Goal.mainID { self.goal = goal } else { extraGoals.put(goal) }
    }

    /// What was deleted and where it stood, so it can be put back (FR-STO-004).
    public enum Deletion: Hashable, Sendable {
        case transaction(LedgerTransaction, at: Int)
        /// `returned` is the goal money that went back to money in hand with it.
        case asset(Asset, at: Int, returned: Decimal = 0)
        case debt(Debt, at: Int)
        case goal(Goal, at: Int)
    }

    @discardableResult
    public mutating func deleteTransaction(_ id: String) -> Deletion? {
        transactions.take(id).map { .transaction($0, at: $1) }
    }
    @discardableResult
    public mutating func deleteAsset(_ id: String) -> Deletion? { assets.take(id).map { .asset($0, at: $1) } }
    /// Deletes what was put aside for the goal and gives the money back to money in hand (FR-CSH-006). Any other asset
    /// is only deleted: nobody knows where its money went.
    @discardableResult
    public mutating func deleteAssetReturningMoney(_ id: String) -> Deletion? {
        guard let (asset, index) = assets.take(id) else { return nil }
        let returned = asset.isGoalCash && settings.openingCash != nil ? asset.quantity : 0
        returnToHand(returned)
        return .asset(asset, at: index, returned: returned)
    }
    @discardableResult
    public mutating func deleteDebt(_ id: String) -> Deletion? { debts.take(id).map { .debt($0, at: $1) } }
    /// The main goal is always there; deleting it empties it. The assets in its account stay.
    @discardableResult
    public mutating func deleteGoal(_ id: String) -> Deletion? {
        guard id == Goal.mainID else { return extraGoals.take(id).map { .goal($0, at: $1) } }
        let old = goal
        goal = Goal(id: Goal.mainID)
        return old == goal ? nil : .goal(old, at: 0)
    }

    /// Puts a deleted record back in its place. If a record with its id has come back in the meantime,
    /// for example from a backup, that one is replaced instead of doubled.
    public mutating func undo(_ deletion: Deletion) {
        switch deletion {
        case .transaction(let record, let index): transactions.putBack(record, at: index)
        case .asset(let record, let index, let returned):
            // A backup that brought the asset back has balanced its money already.
            if !assets.contains(where: { $0.id == record.id }) { returnToHand(-returned) }
            assets.putBack(record, at: index)
        case .debt(let record, let index): debts.putBack(record, at: index)
        case .goal(let record, _) where record.id == Goal.mainID: goal = record
        case .goal(let record, let index): extraGoals.putBack(record, at: index)
        }
    }
}

extension Array where Element: Identifiable {
    mutating func put(_ element: Element) {
        if let i = firstIndex(where: { $0.id == element.id }) { self[i] = element } else { append(element) }
    }
    mutating func take(_ id: Element.ID) -> (Element, Int)? {
        guard let i = firstIndex(where: { $0.id == id }) else { return nil }
        return (remove(at: i), i)
    }
    mutating func putBack(_ element: Element, at index: Int) {
        if contains(where: { $0.id == element.id }) { put(element) } else { insert(element, at: Swift.min(index, count)) }
    }
}
