import Foundation

/// Why a dollar asset has no return in lira.
public enum MissingRate: Hashable, Sendable {
    /// Today's dollar rate hasn't been entered, so it has no lira value either.
    case today
    /// The rate on the day of a purchase isn't known: "kur bilgisi yok".
    case purchase
}

/// An asset with its figures. Lira unless the name says `own`.
public struct Holding: Identifiable, Hashable, Sendable {
    public let asset: Asset
    /// Quantity × price, at today's rate for a dollar asset (FR-AST-001).
    public let value: Decimal
    /// What was paid. Nil when a purchase rate is missing.
    public let cost: Decimal?
    /// Value minus cost. Nil when a rate is missing. For a dollar asset the exchange gain is part of it.
    public let gain: Decimal?
    /// Gain ÷ cost. Nil when there is no gain to show or no cost was entered.
    public let gainRatio: Decimal?
    public let missingRate: MissingRate?
    public let dividends: Decimal
    /// The same in the asset's own currency. Always known.
    public let ownValue: Decimal, ownCost: Decimal, ownGain: Decimal
    public let ownGainRatio: Decimal?
    /// Value ÷ the target per asset. Nil when there is no target.
    public let targetShare: Decimal?
    public var id: String { asset.id }

    init(_ asset: Asset, settings: LedgerSettings) {
        let isDollar = asset.currency == .dollar
        // A rate below zero is a missing one, as in `isDollarRateMissing`: the value stays out of every total.
        let rate: Decimal = isDollar ? max(0, settings.dollarRate) : 1
        let ownValue = asset.quantity * asset.price, ownCost = asset.quantity * asset.averageCost
        let value = ownValue * rate, cost = asset.liraCost
        let missing: MissingRate? = isDollar && rate <= 0 ? .today : cost == nil ? .purchase : nil
        var gain: Decimal?, gainRatio: Decimal?
        if missing == nil, let cost {
            gain = value - cost
            if cost > 0 { gainRatio = (value - cost).divided(by: cost) }
        }
        self.asset = asset
        self.value = value
        self.cost = cost
        self.gain = gain
        self.gainRatio = gainRatio
        self.missingRate = missing
        self.dividends = asset.dividends * rate
        self.ownValue = ownValue
        self.ownCost = ownCost
        self.ownGain = ownValue - ownCost
        self.ownGainRatio = ownCost > 0 ? (ownValue - ownCost).divided(by: ownCost) : nil
        self.targetShare = settings.assetTarget > 0 ? value.divided(by: settings.assetTarget) : nil
    }
}

/// Several assets together, the most valuable first.
public struct HoldingGroup: Hashable, Sendable {
    public let holdings: [Holding]
    /// Everything's value in lira.
    public let value: Decimal
    /// Cost, gain and dividends of the assets whose lira cost is known.
    public let cost: Decimal, gain: Decimal, dividends: Decimal
    /// Gain ÷ cost. Nil when no cost is known.
    public let gainRatio: Decimal?
    /// How many assets the cost, gain, dividends and return leave out, because a rate is missing.
    public let leftOut: Int
    /// Number of assets × the target per asset. Nil when there is no target or no asset.
    public let target: Decimal?
    /// Value ÷ target.
    public let targetShare: Decimal?

    /// Profit or loss plus the dividends received (FR-AST-005).
    public var totalReturn: Decimal { gain + dividends }
    /// The return and the gain don't cover everything: say so (FR-AST-003).
    public var isPartial: Bool { leftOut > 0 }
    /// No asset's return is known, so there is no figure to show.
    public var hasNoReturn: Bool { leftOut > 0 && leftOut == holdings.count }
    public var isEmpty: Bool { holdings.isEmpty }

    init(_ assets: [Asset], settings: LedgerSettings) {
        let all = assets.map { Holding($0, settings: settings) }.sorted { $0.value > $1.value }
        let known = all.filter { $0.missingRate == nil }
        let value = all.sum(\.value), cost = known.sum { $0.cost ?? 0 }, gain = known.sum { $0.gain ?? 0 }
        let target: Decimal? = settings.assetTarget > 0 && !all.isEmpty ? settings.assetTarget * Decimal(all.count) : nil
        self.holdings = all
        self.value = value
        self.cost = cost
        self.gain = gain
        self.dividends = known.sum(\.dividends)
        self.gainRatio = cost > 0 ? gain.divided(by: cost) : nil
        self.leftOut = all.count - known.count
        self.target = target
        self.targetShare = target.flatMap { value.divided(by: $0) }
    }
}

extension Ledger {
    public func holding(_ asset: Asset) -> Holding { Holding(asset, settings: settings) }

    /// Assets outside the goal account that are neither crypto nor cash (FR-AST-001).
    public var portfolio: HoldingGroup {
        group { !$0.inGoalAccount && $0.kind != .crypto && $0.kind != .cash }
    }
    /// Assets that belong to the main goal.
    public var goalAccount: HoldingGroup { group(\.inGoalAccount) }
    /// Assets of one kind, outside the goal account.
    public func holdings(of kind: AssetKind) -> HoldingGroup { group { !$0.inGoalAccount && $0.kind == kind } }
    public var allHoldings: HoldingGroup { group { _ in true } }

    /// There are dollar assets, but today's rate is missing, so the totals leave their value out.
    public var isDollarRateMissing: Bool { settings.dollarRate <= 0 && assets.contains { $0.currency == .dollar } }

    private func group(_ isIncluded: (Asset) -> Bool) -> HoldingGroup {
        HoldingGroup(assets.filter(isIncluded), settings: settings)
    }

    /// Today's rate and prices from the price form. An asset that isn't in `prices`, or whose price is the
    /// same, keeps its date.
    public mutating func updatePrices(dollarRate: Decimal, prices: [Asset.ID: Decimal], today: Day) {
        settings.dollarRate = dollarRate
        assets = assets.map { asset in prices[asset.id].map { asset.priced(at: $0, today: today) } ?? asset }
    }
}
