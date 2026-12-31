import Foundation

/// One purchase of an asset (FR-AST-002).
public struct Lot: Hashable, Sendable {
    /// Nil when nobody recorded the day.
    public let day: Day?
    public let quantity: Decimal
    /// In the asset's own currency.
    public let unitPrice: Decimal
    /// Lira per dollar on that day. Nil when unknown, and always nil for a lira asset, which needs none.
    public let rate: Decimal?

    public init(day: Day?, quantity: Decimal, unitPrice: Decimal, rate: Decimal? = nil) {
        self.day = day
        self.quantity = quantity
        self.unitPrice = unitPrice
        self.rate = rate.flatMap { $0 > 0 ? $0 : nil }
    }
}

/// Something a person owns.
///
/// Quantity, average cost, currency and lots only change together, through `applying(_:today:)` and
/// `adding(_:)`, so the lots always add up to the quantity and the average.
public struct Asset: Identifiable, Hashable, Sendable {
    public var id: String
    public var name: String
    public private(set) var kind: AssetKind
    public private(set) var currency: Currency
    public private(set) var quantity: Decimal
    /// Per unit, in the asset's own currency.
    public private(set) var averageCost: Decimal
    /// What is known about the purchases. Empty when nothing is, for example after a trip through the
    /// web version, which drops keys it doesn't know.
    public private(set) var lots: [Lot]
    /// Per unit, today, in the asset's own currency.
    public private(set) var price: Decimal
    /// The day the price was entered.
    public private(set) var priceDay: Day?
    /// Received so far, in the asset's own currency.
    public var dividends: Decimal
    /// Belongs to the main goal's account instead of the portfolio.
    public var inGoalAccount: Bool

    /// For the backup reader and for tests. Lots that don't add up to the quantity and the average cost
    /// mean that the file was edited elsewhere; they are dropped, and with them the purchase rate.
    init(id: String, name: String, kind: AssetKind, currency: Currency, quantity: Decimal, averageCost: Decimal, lots: [Lot] = [],
         price: Decimal, priceDay: Day?, dividends: Decimal = 0, inGoalAccount: Bool = false) {
        self.id = id
        self.name = name
        self.kind = kind
        self.currency = currency
        self.quantity = quantity
        self.averageCost = averageCost
        self.lots = Asset.checked(lots, currency: currency, quantity: quantity, averageCost: averageCost)
        self.price = price
        self.priceDay = priceDay
        self.dividends = dividends
        self.inGoalAccount = inGoalAccount
    }

    // MARK: Purchases

    /// The same asset after another purchase. The average cost is recalculated and the purchase is kept
    /// as a lot (FR-AST-004). A purchase of nothing changes nothing.
    public func adding(_ purchase: Lot) -> Asset {
        guard purchase.quantity > 0, quantity + purchase.quantity > 0 else { return self }
        let purchase = Lot(day: purchase.day, quantity: purchase.quantity, unitPrice: purchase.unitPrice,
                           rate: currency == .dollar ? purchase.rate : nil)
        // What was there before without a record becomes one purchase about which little is known.
        let before = lots.isEmpty && quantity > 0 ? [Lot(day: nil, quantity: quantity, unitPrice: averageCost)] : lots
        var asset = self
        let cost = quantity * averageCost + purchase.quantity * purchase.unitPrice
        asset.quantity = quantity + purchase.quantity
        asset.averageCost = (cost / asset.quantity).tidied
        asset.lots = Asset.checked(before + [purchase], currency: currency, quantity: asset.quantity, averageCost: asset.averageCost)
        return asset
    }

    /// What was paid in lira. Nil when a purchase rate is missing: never zero, never a guess (FR-AST-003).
    public var liraCost: Decimal? {
        guard currency == .dollar else { return quantity * averageCost }
        // Nothing paid needs no rate.
        if quantity == 0 || averageCost == 0 { return 0 }
        if lots.isEmpty { return nil }
        var total: Decimal = 0
        for lot in lots where lot.unitPrice != 0 {
            guard let rate = lot.rate else { return nil }
            total += lot.quantity * lot.unitPrice * rate
        }
        return total
    }

    /// The average lira price of the dollars that were paid. Nil for a lira asset and when unknown.
    public var purchaseRate: Decimal? {
        guard currency == .dollar, let liraCost, liraCost > 0 else { return nil }
        // A single lot, or equal rates, must give back exactly the rate that was typed.
        let rates = Set(lots.lazy.filter { $0.unitPrice != 0 }.compactMap(\.rate))
        if rates.count == 1 { return rates.first }
        return liraCost.divided(by: quantity * averageCost)?.tidied
    }

    // MARK: Editing

    /// The asset with what the form holds (FR-AST-004).
    ///
    /// - Nothing changed about the holding: the lots stay.
    /// - Only a smaller quantity: every lot shrinks by the same share, so the average cost stays.
    /// - Anything else: one lot with the rate that was typed, or with none.
    ///
    /// The price gets today's date when it changed. Cash is always worth 1 per unit.
    public func applying(_ edit: AssetEdit, today: Day) -> Asset {
        let edit = edit.normalized
        var asset = self
        asset.name = edit.name.trimmed.limited(to: TextLimit.short)
        asset.kind = edit.kind
        asset.dividends = edit.dividends
        asset.inGoalAccount = edit.inGoalAccount
        if edit.price != price || priceDay == nil { asset.priceDay = today }
        asset.price = edit.price

        let sameTerms = edit.currency == currency && edit.averageCost == averageCost && edit.purchaseRate == purchaseRate
        asset.currency = edit.currency
        asset.quantity = edit.quantity
        asset.averageCost = edit.averageCost
        if sameTerms, edit.quantity == quantity { return asset }
        if sameTerms, edit.quantity > 0, edit.quantity < quantity {
            asset.lots = Asset.scaled(lots, to: edit.quantity, of: quantity)
        } else {
            asset.lots = [Lot(day: nil, quantity: edit.quantity, unitPrice: edit.averageCost, rate: edit.purchaseRate)]
        }
        asset.lots = Asset.checked(asset.lots, currency: asset.currency, quantity: asset.quantity, averageCost: asset.averageCost)
        return asset
    }

    /// A new asset from the form.
    public init(_ edit: AssetEdit, id: String = Ledger.newID(), today: Day) {
        let blank = Asset(id: id, name: "", kind: edit.kind, currency: edit.currency, quantity: 0, averageCost: 0, price: 0, priceDay: nil)
        self = blank.applying(edit, today: today)
    }

    /// The asset with a new price. The date changes only when the price does.
    public func priced(at newPrice: Decimal, today: Day) -> Asset {
        guard newPrice != price, kind != .cash else { return self }
        var asset = self
        asset.price = newPrice
        asset.priceDay = today
        return asset
    }

    // MARK: Lots

    /// This asset with the purchases of `other`, if it has none itself and is the same holding.
    func keepingLots(of other: Asset) -> Asset {
        guard lots.isEmpty, other.id == id, other.currency == currency, other.quantity == quantity, other.averageCost == averageCost
        else { return self }
        var asset = self
        asset.lots = other.lots
        return asset
    }

    private static func scaled(_ lots: [Lot], to new: Decimal, of old: Decimal) -> [Lot] {
        guard let largest = lots.indices.max(by: { lots[$0].quantity < lots[$1].quantity }) else { return [] }
        // Multiply first, and give the largest lot the remainder, so the lots add up exactly. A small one could
        // fall below zero by the rounding of the others.
        var quantities = lots.map { ($0.quantity * new / old).tidied }
        quantities[largest] = 0
        quantities[largest] = new - quantities.sum { $0 }
        return zip(lots, quantities).map { Lot(day: $0.day, quantity: $1, unitPrice: $0.unitPrice, rate: $0.rate) }
    }

    /// The lots, or none when they contradict the quantity or the average, or say nothing at all.
    private static func checked(_ lots: [Lot], currency: Currency, quantity: Decimal, averageCost: Decimal) -> [Lot] {
        guard !lots.isEmpty, quantity > 0, lots.allSatisfy({ $0.quantity >= 0 && $0.unitPrice >= 0 }) else { return [] }
        if lots.count == 1, lots[0].day == nil, lots[0].rate == nil { return [] }
        guard lots.sum(\.quantity) == quantity else { return [] }
        // The average was rounded when it was stored, and shrinking rounds each lot, so it only has to
        // agree to one part in a hundred million.
        let paid = lots.sum { $0.quantity * $0.unitPrice }, expected = quantity * averageCost
        guard (paid - expected).magnitude * 100_000_000 <= expected.magnitude else { return [] }
        return currency == .dollar ? lots : lots.map { Lot(day: $0.day, quantity: $0.quantity, unitPrice: $0.unitPrice) }
    }
}

/// What the asset form holds while it is open.
public struct AssetEdit: Hashable, Sendable {
    public var name = ""
    public var kind = AssetKind.stock
    public var currency = Currency.lira
    public var quantity: Decimal = 0
    public var averageCost: Decimal = 0
    /// Lira per dollar when it was bought. Nil when unknown; ignored for a lira asset.
    public var purchaseRate: Decimal?
    public var price: Decimal = 0
    public var dividends: Decimal = 0
    public var inGoalAccount = false

    /// An empty form.
    public init(inGoalAccount: Bool = false) { self.inGoalAccount = inGoalAccount }

    /// The form for an existing asset. Saving it unchanged changes nothing (FR-NUM-004).
    public init(_ asset: Asset) {
        name = asset.name
        kind = asset.kind
        currency = asset.currency
        quantity = asset.quantity
        averageCost = asset.averageCost
        purchaseRate = asset.purchaseRate
        price = asset.price
        dividends = asset.dividends
        inGoalAccount = asset.inGoalAccount
    }

    /// Cash is counted in units of 1 and pays no dividend; a lira asset has no rate.
    var normalized: AssetEdit {
        var edit = self
        if kind == .cash {
            edit.averageCost = 1
            edit.price = 1
            edit.dividends = 0
        }
        if currency == .lira || (purchaseRate ?? 0) <= 0 { edit.purchaseRate = nil }
        return edit
    }
}
