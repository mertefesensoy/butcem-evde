import Foundation

/// How high water stands. The level is always a true number, and full always means done (FR-LAK-003).
public struct WaterLevel: Hashable, Sendable {
    /// The exact share. It may be below 0 or above 1; use it for the number that is shown.
    public let ratio: Decimal
    /// 0 to 1, for drawing. It is 1 only when the ratio is at least 1.
    public let fraction: Double
    public var isFull: Bool { ratio >= 1 }

    /// Part ÷ whole. Without a whole there is no water.
    public init(_ part: Decimal, of whole: Decimal) {
        self.init(ratio: whole > 0 ? part.divided(by: whole) ?? 0 : 0)
    }
    public init(ratio: Decimal) {
        self.ratio = ratio
        fraction = ratio >= 1 ? 1 : min(1.0.nextDown, max(0, ratio.drawable))
    }
}

/// The summary's lake card (FR-LAK-002): full height is everything owned, water is net worth, sky is debt.
public enum SummaryLake: Hashable, Sendable {
    /// Nothing owned and nothing owed.
    case nothingYet
    case water(WaterLevel)
    /// More is owed than owned: the lake is empty, and the text says why.
    case debtIsLarger
}

/// The savings-rate bowl.
public enum SavingsBowl: Hashable, Sendable {
    /// No income this month, so there is no rate.
    case noIncome
    /// More was spent than came in: the bowl is empty. The rate is below zero.
    case overspent(rate: Decimal)
    case water(WaterLevel)
}

extension MonthSummary {
    public var savingsBowl: SavingsBowl {
        guard let rate = savingsRate else { return .noIncome }
        return rate < 0 ? .overspent(rate: rate) : .water(WaterLevel(ratio: rate))
    }
}

/// What net worth is made of (FR-SUM-001).
public struct NetWorth: Hashable, Sendable {
    public struct Part: Identifiable, Hashable, Sendable {
        public let kind: AssetKind
        public let value: Decimal
        public var id: AssetKind { kind }
    }
    /// Every asset's value.
    public let owned: Decimal
    /// The instalments left.
    public let owed: Decimal
    /// Kinds that have an asset outside the goal account, in the fixed order of `AssetKind`.
    public let parts: [Part]
    /// Nil when no asset belongs to the goal account.
    public let goalAccount: Decimal?
    public var amount: Decimal { owned - owed }

    public var lake: SummaryLake {
        if owed > owned { return .debtIsLarger }
        return owned > 0 ? .water(WaterLevel(amount, of: owned)) : .nothingYet
    }
}

extension Ledger {
    public func netWorth(today: Day) -> NetWorth {
        let goal = goalAccount
        return NetWorth(
            owned: allHoldings.value,
            owed: remainingDebt(today: today),
            parts: AssetKind.allCases.compactMap { kind in
                let group = holdings(of: kind)
                return group.isEmpty ? nil : NetWorth.Part(kind: kind, value: group.value)
            },
            goalAccount: goal.isEmpty ? nil : goal.value)
    }
}
