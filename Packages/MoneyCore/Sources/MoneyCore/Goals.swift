import Foundation

/// How far a goal is (FR-GOL-001).
public struct GoalProgress: Identifiable, Hashable, Sendable {
    public let goal: Goal
    /// The value of the goal account, in lira. Zero for a further goal.
    public let account: Decimal
    public var id: String { goal.id }
    /// A price has been entered.
    public var isSet: Bool { goal.price > 0 }
    /// What the person already has plus the goal account.
    public var saved: Decimal { goal.saved + account }
    public var remaining: Decimal { max(0, goal.price - saved) }
    /// Saved ÷ price, as an exact share; above 1 when there is more than needed. Zero without a price.
    public var ratio: Decimal { isSet ? saved.divided(by: goal.price) ?? 0 : 0 }
    public var isReached: Bool { isSet && remaining == 0 }
    /// The lake or the bowl: 0 to 1, full only when the goal is reached (FR-LAK-001).
    public var level: WaterLevel { WaterLevel(saved, of: goal.price) }

    /// Remaining ÷ monthly saving, in whole months, rounded up (FR-GOL-002). Nil when nothing is saved
    /// monthly or it would take a thousand years. `monthly` defaults to the goal's own figure.
    public func timeLeft(saving monthly: Decimal? = nil) -> MonthSpan? {
        let monthly = monthly ?? goal.monthlySaving
        guard isSet, monthly > 0, let months = remaining.divided(by: monthly), months < 12_000,
              let whole = months.rounded(0, .up).wholeNumber else { return nil }
        return MonthSpan(months: whole)
    }

    /// The month in which it would be reached.
    public func reachedMonth(today: Day, saving monthly: Decimal? = nil) -> Month? {
        timeLeft(saving: monthly).map { Month(today).adding($0.months) }
    }

    /// Where the "what if I saved this much" slider starts and ends.
    public var trial: SavingTrial { SavingTrial(self) }
}

/// The slider that tries out a monthly saving, in steps of 100 lira.
public struct SavingTrial: Hashable, Sendable {
    /// The goal's own monthly saving, or what would reach it in three years.
    public let start: Decimal
    public let range: ClosedRange<Double>
    public static let step: Decimal = 100

    init(_ progress: GoalProgress) {
        let step = SavingTrial.step
        let threeYears = max(step, (progress.remaining / 36 / step).rounded(0) * step)
        start = progress.goal.monthlySaving > 0 ? progress.goal.monthlySaving : threeYears
        let end = max(1000, (start * 5 / 2 / 1000).rounded(0, .up) * 1000)
        range = min(step, start).drawable...end.drawable
    }

    /// The slider's position as an amount: the nearest step, never below one step.
    public static func amount(at position: Double) -> Decimal {
        guard position.isFinite, abs(position) < 1e15 else { return step }
        return max(step, Decimal(Int((position / 100).rounded())) * step)
    }
}

extension Asset {
    /// The lira that "add to the goal" fills: the cash asset "Birikim" in the goal account.
    public var isGoalCash: Bool { inGoalAccount && kind == .cash && currency == .lira && name == Ledger.goalCashName && price == 1 }
}

extension Ledger {
    /// The name of the cash asset that "add to the goal" fills. A stored word, not a label.
    static let goalCashName = "Birikim"

    public var goalProgress: GoalProgress { GoalProgress(goal: goal, account: goalAccount.value) }
    public var extraGoalProgress: [GoalProgress] { extraGoals.map { GoalProgress(goal: $0, account: 0) } }

    /// The lira that "add to the goal" has put aside. Each of them left money in hand, so the opening amount and this
    /// belong together: whatever changes one from outside has to balance the other (`RestorePlan`).
    public var goalCash: Decimal { assets.reduce(0) { $1.isGoalCash ? $0 + $1.quantity : $0 } }

    /// Goal money goes back to money in hand, so net worth stays the same (ADR-0019, FR-CSH-006). Nothing happens while
    /// money in hand hasn't been started.
    public mutating func returnToHand(_ amount: Decimal) {
        if let opening = settings.openingCash { settings.openingCash = opening + amount }
    }

    /// Adds money to a goal with an amount alone (FR-GOL-003). For the main goal it goes into a lira cash
    /// asset named "Birikim" in the goal account, made on first use, and leaves money in hand, so net worth
    /// stays the same (ADR-0019). While money in hand hasn't been started, net worth rises by it as before. For a
    /// further goal it raises what is saved, and nothing else. Nothing happens for an amount of zero or less.
    public mutating func addToGoal(_ id: String = Goal.mainID, amount: Decimal, today: Day) {
        guard amount > 0 else { return }
        if id != Goal.mainID {
            if let i = extraGoals.firstIndex(where: { $0.id == id }) { extraGoals[i].saved += amount }
            return
        }
        returnToHand(-amount)
        if let existing = assets.first(where: \.isGoalCash) {
            var edit = AssetEdit(existing)
            edit.quantity += amount
            put(existing.applying(edit, today: today))
        } else {
            var edit = AssetEdit(inGoalAccount: true)
            edit.name = Ledger.goalCashName
            edit.kind = .cash
            edit.quantity = amount
            put(Asset(edit, today: today))
        }
    }
}
