import Foundation

/// The little that widgets may know (FR-STO-002): the main goal, net worth and the next instalments. No
/// records, no notes, no names of assets.
///
/// Widgets are drawn on days when the app wasn't opened, so the figures that change by themselves can be
/// asked for any day: `netWorth(on:)`, `nextPayments(on:)`.
public struct WidgetSnapshot: Hashable, Sendable {
    /// The day it was written.
    public let day: Day
    /// There is no record yet: the widget invites instead of showing zeros.
    public let isEmpty: Bool
    /// The app's lock is on. Then there is no amount and no name in the file at all, so nothing can leak.
    public let hidesAmounts: Bool
    public let isGoalSet: Bool
    /// There is a dollar asset but no dollar rate, so it counts as zero and net worth is incomplete.
    public let isDollarRateMissing: Bool
    /// Saved ÷ price, cut to six places. The percentage reads as in the app.
    let goalRatio: Decimal
    /// Empty and zero when amounts are hidden.
    public let goalName: String
    public let goalPrice: Decimal, goalSaved: Decimal
    let owned: Decimal
    /// What is still owed after `lastDay`.
    let owedLater: Decimal
    /// The instalments between `day` and `lastDay`, without name and amount when these are hidden.
    let payments: [Payment]

    /// Far enough for the next two instalments of every plan.
    static let dayCount = 62
    /// After this day the figures no longer follow the calendar; the app has to be opened.
    public var lastDay: Day { day.adding(days: WidgetSnapshot.dayCount) }

    public init(_ ledger: Ledger, today: Day, hidesAmounts: Bool = false) {
        let goal = ledger.goalProgress, last = today.adding(days: WidgetSnapshot.dayCount)
        let payments = ledger.payments(after: today, through: last)
        day = today
        isEmpty = ledger.isEmpty && !goal.isSet
        self.hidesAmounts = hidesAmounts
        isGoalSet = goal.isSet
        isDollarRateMissing = ledger.isDollarRateMissing
        goalRatio = goal.ratio.rounded(10, .down)
        goalName = hidesAmounts ? "" : goal.goal.name
        goalPrice = hidesAmounts ? 0 : goal.goal.price
        goalSaved = hidesAmounts ? 0 : goal.saved
        owned = hidesAmounts ? 0 : ledger.allHoldings.value
        owedLater = hidesAmounts ? 0 : ledger.remainingDebt(today: last)
        self.payments = hidesAmounts ? payments.map(\.withoutAmount) : payments
    }

    // MARK: Figures

    public var goalLevel: WaterLevel { WaterLevel(ratio: goalRatio) }
    /// Nil when amounts are hidden.
    public var goalRemaining: Decimal? { hidesAmounts ? nil : max(0, goalPrice - goalSaved) }

    /// The instalments after this day, the earliest first.
    public func nextPayments(on today: Day) -> [Payment] { payments.filter { $0.day > today } }

    /// An instalment that has come due no longer counts as debt, just as in the app. Nil when amounts are hidden.
    public func netWorth(on today: Day) -> Decimal? { remainingDebt(on: today).map { owned - $0 } }
    /// The instalments after this day. Nil when amounts are hidden.
    public func remainingDebt(on today: Day) -> Decimal? { hidesAmounts ? nil : owedLater + nextPayments(on: today).total }
}

private extension Payment {
    var withoutAmount: Payment { Payment(debtID: "", name: "", day: day, amount: 0, number: number, count: count) }
}

// MARK: - The file

extension WidgetSnapshot {
    private static let version = 1

    /// Shared by the app, which writes it, and the widgets, which read it.
    public static let fileName = "widget.json"

    public func write(to folder: URL, files: any FileAccess = DiskFiles()) throws(StorageProblem) {
        do {
            try files.write(data, to: WidgetSnapshot.file(in: folder), protection: .untilFirstUnlock)
        } catch {
            throw StorageProblem(error)
        }
    }

    /// Nil when there is no snapshot, or none that this version can read. The widget then asks to open the app.
    public static func read(from folder: URL, files: any FileAccess = DiskFiles()) -> WidgetSnapshot? {
        (try? files.read(file(in: folder))).flatMap(WidgetSnapshot.init(data:))
    }

    private static func file(in folder: URL) -> URL { folder.appendingPathComponent(fileName, isDirectory: false) }

    var data: Data {
        JSONValue.object([
            "version": .number(WidgetSnapshot.version), "day": .string(day.text), "isEmpty": .bool(isEmpty),
            "hidesAmounts": .bool(hidesAmounts), "isGoalSet": .bool(isGoalSet),
            "isDollarRateMissing": .bool(isDollarRateMissing), "goalRatio": .number(goalRatio),
            "goalName": .string(goalName), "goalPrice": .number(goalPrice), "goalSaved": .number(goalSaved),
            "owned": .number(owned), "owedLater": .number(owedLater),
            "payments": .array(payments.map {
                .object(["debt": .string($0.debtID), "name": .string($0.name), "day": .string($0.day.text), "amount": .number($0.amount),
                         "number": .number($0.number), "count": .number($0.count)])
            }),
        ]).data
    }

    init?(data: Data) {
        guard let fields = (try? JSONValue(data))?.object, fields["version"] == .number(WidgetSnapshot.version),
              let day = fields.day("day"), let isEmpty = fields.flag("isEmpty"), let hidesAmounts = fields.flag("hidesAmounts"),
              let isGoalSet = fields.flag("isGoalSet"), let isDollarRateMissing = fields.flag("isDollarRateMissing"),
              let goalRatio = fields.decimal("goalRatio"), let goalName = fields.text("goalName"),
              let goalPrice = fields.decimal("goalPrice"), let goalSaved = fields.decimal("goalSaved"),
              let owned = fields.decimal("owned"), let owedLater = fields.decimal("owedLater"), let list = fields["payments"]?.array
        else { return nil }
        self.day = day
        self.isEmpty = isEmpty
        self.hidesAmounts = hidesAmounts
        self.isGoalSet = isGoalSet
        self.isDollarRateMissing = isDollarRateMissing
        self.goalRatio = goalRatio
        self.goalName = goalName
        self.goalPrice = goalPrice
        self.goalSaved = goalSaved
        self.owned = owned
        self.owedLater = owedLater
        payments = list.compactMap { item in
            guard let x = item.object, let debt = x.text("debt"), let name = x.text("name"), let day = x.day("day"),
                  let amount = x.decimal("amount"), let number = x.decimal("number")?.wholeNumber, let count = x.decimal("count")?.wholeNumber
            else { return nil }
            return Payment(debtID: debt, name: name, day: day, amount: amount, number: number, count: count)
        }
        if payments.count != list.count { return nil }
    }
}

private extension [String: JSONValue] {
    func text(_ key: String) -> String? { if case .string(let text)? = self[key] { text } else { nil } }
    func flag(_ key: String) -> Bool? { if case .bool(let value)? = self[key] { value } else { nil } }
    func day(_ key: String) -> Day? { text(key).flatMap { Day($0) } }
    /// Everything owned is quantity × price × rate, so it may pass the limit for typed numbers.
    func decimal(_ key: String) -> Decimal? { if case .number(let text)? = self[key] { Decimal(exact: text, wholeDigits: 100) } else { nil } }
}
