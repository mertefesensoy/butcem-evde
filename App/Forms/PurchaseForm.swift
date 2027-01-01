import MoneyCore
import SwiftUI

/// Another purchase of an asset while its form is open (FR-AST-004).
struct PurchaseDraft: Equatable {
    let asset: Asset
    var quantity: NumberField
    var price: NumberField
    var rate: NumberField
    var day: Day

    init(_ asset: Asset, today: Day, input: NumberInput) {
        self.asset = asset
        quantity = NumberField(input: input)
        price = quantity
        rate = quantity
        day = today
    }

    /// Where its calendar ends, and the latest day "Kaydet" takes (FR-CAL-003). A purchase is always a new record, also
    /// of an asset that has been there for long.
    func latestDay(today: Day) -> Day { .latest(today: today, saved: nil) }

    /// The asset after the purchase, or the first field that is wrong.
    func bought(today: Day) throws(FieldProblem) -> Asset {
        let quantity = try quantity.needed(.quantity), price = try price.needed(.price)
        let day = try day.notAfter(latestDay(today: today))
        let rate = asset.currency == .dollar ? try rate.orZero(.rate) : 0
        return asset.adding(Lot(day: day, quantity: quantity, unitPrice: price, rate: rate))
    }

    /// The new average, as soon as quantity and price can be read.
    var newAverage: Decimal? {
        guard let quantity = quantity.readable, quantity > 0, let price = price.readable, price > 0 else { return nil }
        return asset.adding(Lot(day: day, quantity: quantity, unitPrice: price)).averageCost
    }

    func change(today: Day) throws(FieldProblem) -> (inout Ledger) -> Void {
        let asset = try bought(today: today)
        return { $0.put(asset) }
    }
}

/// "Alım ekle".
struct PurchaseForm: View {
    @State private var draft: PurchaseDraft
    private let start: PurchaseDraft
    @Environment(AppModel.self) private var model

    init(_ draft: PurchaseDraft) {
        start = draft
        _draft = State(initialValue: draft)
    }

    var body: some View {
        let currency = draft.asset.currency
        NavigationStack {
            Form {
                Section {
                    NumberRow(name: Text("Alınan adet"), number: $draft.quantity, field: .quantity)
                    NumberRow(name: currency == .dollar ? Text("Alış fiyatı (USD)") : Text("Alış fiyatı (TL)"),
                              number: $draft.price, field: .price, unit: currency)
                    DayRow(name: "Tarih", day: $draft.day, latest: draft.latestDay(today: model.today))
                } header: {
                    Text(verbatim: draft.asset.name).quiet()
                }
                if currency == .dollar {
                    Section { RateRow(rate: $draft.rate) } footer: { RateRow.footer }
                }
                Section {
                    if let average = draft.newAverage {
                        AmountRow(Text("Yeni ort. maliyet"), NumberFormat(language: model.language).price(average, in: currency))
                    }
                } footer: {
                    if model.ledger.cashInHand(today: model.today) == nil {
                        Text("Aylık yatırım toplamına eklemek için Aylar'da ayrıca kayıt ekle.").quiet()
                    } else {
                        Text("Eldeki parandan düşmesi ve aylık yatırım toplamına girmesi için Aylar'da ayrıca kayıt ekle.").quiet()
                    }
                }
            }
            .formPage("Alım ekle", hasChanges: draft != start, startsAt: .quantity,
                      fields: [.quantity, .price] + (currency == .dollar ? [.rate] : []),
                      edit: { () throws(FieldProblem) in try draft.change(today: model.today) })
        }
    }
}
