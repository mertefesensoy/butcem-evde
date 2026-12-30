import MoneyCore
import SwiftUI

/// Today's dollar rate and prices while their form is open.
struct PricesDraft: Equatable {
    struct Row: Equatable, Identifiable {
        let asset: Asset
        var price: NumberField
        fileprivate let start: NumberField
        var id: Asset.ID { asset.id }

        fileprivate init(_ asset: Asset, input: NumberInput) {
            self.asset = asset
            price = NumberField(asset.price, input: input)
            start = price
        }
    }

    var dollarRate: NumberField
    /// The most valuable first. Cash has no price.
    var rows: [Row]

    init(_ ledger: Ledger, input: NumberInput) {
        dollarRate = NumberField(ledger.settings.dollarRate, input: input)
        rows = ledger.allHoldings.holdings.map(\.asset).filter { $0.kind != .cash }.map { Row($0, input: input) }
    }

    /// What can be typed in, from top to bottom.
    var fields: [FormField] { [.rate] + rows.map { .priceOf($0.id) } }

    /// Only what was touched is read, so an old price that was never entered keeps nobody from saving the
    /// rest. A price that was emptied is a mistake, not zero.
    func change(today: Day) throws(FieldProblem) -> (inout Ledger) -> Void {
        let rate = try dollarRate.orZero(.rate)
        var prices: [Asset.ID: Decimal] = [:]
        for row in rows where row.price != row.start { prices[row.id] = try row.price.needed(.priceOf(row.id)) }
        return { [prices] in $0.updatePrices(dollarRate: rate, prices: prices, today: today) }
    }
}

/// "Fiyatları güncelle".
struct PricesForm: View {
    @State private var draft: PricesDraft
    private let start: PricesDraft
    @Environment(AppModel.self) private var model

    init(_ draft: PricesDraft) {
        start = draft
        _draft = State(initialValue: draft)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section { NumberRow(name: Text("Dolar kuru (TL)"), number: $draft.dollarRate, field: .rate, unit: .lira) } footer: {
                    if draft.rows.isEmpty { source }
                }
                if !draft.rows.isEmpty {
                    Section {
                        ForEach($draft.rows) { $row in
                            NumberRow(name: Text(verbatim: "\(row.asset.name) (\(row.asset.currency.rawValue))"), number: $row.price,
                                      field: .priceOf(row.id), unit: row.asset.currency,
                                      note: row.asset.priceDay.map { Text(verbatim: $0.longText(in: model.language)) })
                        }
                    } header: {
                        Text("Birim fiyatlar").quiet()
                    } footer: {
                        source
                    }
                }
            }
            .formPage("Fiyatları güncelle", hasChanges: draft != start, fields: draft.fields,
                      edit: { () throws(FieldProblem) in try draft.change(today: model.today) })
        }
    }

    private var source: some View { Text("Fiyatları sen yazarsın; uygulama internete bağlanmaz.").quiet() }
}
