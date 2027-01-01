import MoneyCore
import SwiftUI

/// An asset while its form is open (FR-AST-002 to 004).
struct AssetDraft: Equatable {
    private let original: Asset?
    private let id: String
    var name: String
    var kind: AssetKind
    var currency: Currency
    /// For cash this is the amount.
    var quantity: NumberField
    var cost: NumberField
    var price: NumberField
    var dividends: NumberField
    /// Lira per dollar on the day of the purchase. Empty when unknown, and never filled in by itself.
    var rate: NumberField
    var inGoalAccount: Bool
    /// For goal money that gets less: whether the difference goes back to money in hand (FR-CSH-006).
    var returnsMoney = true

    var isNew: Bool { original == nil }
    var purchases: Int { original?.lots.count ?? 0 }
    /// A dollar asset from an old backup: nobody knows what the dollars cost.
    var hadNoRate: Bool { original.map { $0.currency == .dollar && $0.purchaseRate == nil } ?? false }

    init(new kind: AssetKind, inGoalAccount: Bool, input: NumberInput) {
        original = nil
        id = Ledger.newID()
        name = ""
        self.kind = kind
        currency = .lira
        quantity = NumberField(input: input)
        cost = quantity
        price = quantity
        dividends = quantity
        rate = quantity
        self.inGoalAccount = inGoalAccount
    }

    init(_ asset: Asset, input: NumberInput) {
        original = asset
        id = asset.id
        name = asset.name
        kind = asset.kind
        currency = asset.currency
        quantity = NumberField(asset.quantity, input: input)
        cost = NumberField(asset.averageCost, input: input)
        price = NumberField(asset.price, input: input)
        dividends = NumberField(asset.dividends, input: input)
        rate = NumberField(asset.purchaseRate ?? 0, input: input)
        inGoalAccount = asset.inGoalAccount
    }

    /// The asset with what was typed, or the first field that is wrong.
    func asset(today: Day) throws(FieldProblem) -> Asset {
        var edit = AssetEdit(inGoalAccount: inGoalAccount)
        edit.kind = kind
        edit.currency = currency
        edit.name = try name.needed(.name)
        edit.quantity = try quantity.needed(.quantity)
        if kind == .cash {
            edit.purchaseRate = cashRate(for: edit.quantity)
        } else {
            edit.averageCost = try cost.orZero(.cost)
            edit.price = try price.needed(.price)
            edit.dividends = try dividends.orZero(.dividends)
            if currency == .dollar { edit.purchaseRate = try rate.orZero(.rate) }
        }
        return original?.applying(edit, today: today) ?? Asset(edit, id: id, today: today)
    }

    /// Cash shows no rate field. The rate it has stays while the money is the same or less; nobody said what
    /// new dollars cost.
    private func cashRate(for quantity: Decimal) -> Decimal? {
        original.flatMap { $0.kind == .cash && quantity <= $0.quantity ? $0.purchaseRate : nil }
    }

    func change(today: Day) throws(FieldProblem) -> (inout Ledger) -> Void {
        let asset = try asset(today: today), returned = returnsMoney ? takenFromGoal ?? 0 : 0
        return {
            $0.put(asset)
            $0.returnToHand(returned)
        }
    }

    /// What saving would take out of the money put aside for the goal. Nil when it isn't that, or doesn't get less.
    var takenFromGoal: Decimal? {
        guard let original, original.isGoalCash, kind == .cash, currency == .lira, inGoalAccount,
              let now = try? quantity.needed(.quantity), now < original.quantity else { return nil }
        return original.quantity - now
    }

    /// Whether saving would make several recorded purchases one.
    func joinsPurchases(today: Day) -> Bool {
        guard purchases > 1, let asset = try? asset(today: today) else { return false }
        return asset.lots.count < purchases
    }
}

/// "Yeni varlık" and "Varlık". Short, because iOS cuts a longer title between the two buttons in large text.
struct AssetForm: View {
    @State private var draft: AssetDraft
    private let start: AssetDraft
    private let id: String?
    private let field: FormField?
    @Environment(AppModel.self) private var model

    /// - Parameters:
    ///   - id: the asset to delete with the last row. Nil for a new one.
    ///   - field: has the keyboard when the form opens.
    init(_ draft: AssetDraft, id: String? = nil, startsAt field: FormField? = nil) {
        start = draft
        self.id = id
        self.field = field
        _draft = State(initialValue: draft)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ChoiceRow(name: "Tür", selection: $draft.kind) {
                        ForEach(AssetKind.allCases) { Text(verbatim: $0.label).tag($0) }
                    }
                    TextRow(name: draft.kind == .cash ? "Ad" : "Ad veya kod", text: $draft.name, field: .name)
                    ChoiceRow(name: "Para birimi", selection: $draft.currency) {
                        ForEach(Currency.allCases) { Text(verbatim: $0.label).tag($0) }
                    }
                    if draft.kind == .cash {
                        NumberRow(name: Text("Tutar"), number: $draft.quantity, field: .quantity, unit: draft.currency)
                        if countsCash, let taken = draft.takenFromGoal {
                            Toggle("Aradaki \(NumberFormat(language: model.language).quantity(taken) + " TL") eldeki parana eklensin", isOn: $draft.returnsMoney)
                        }
                    }
                } footer: {
                    if draft.kind == .cash, countsCash {
                        Text("Maaş hesabını ekleme: oradaki para, Özet'teki Eldeki para içinde zaten sayılır.").quiet()
                    }
                }
                if draft.kind != .cash {
                    numbers
                    if draft.currency == .dollar { rate }
                }
                Section { Toggle("Hedef hesabına ait", isOn: $draft.inGoalAccount) }
                if let id, let asset = model.ledger.assets.first(where: { $0.id == id }) {
                    DeleteRow(question: DeleteQuestion(asset, countsCash: countsCash, language: model.language),
                              deleteReturningMoney: { $0.deleteAssetReturningMoney(id) }) { $0.deleteAsset(id) }
                }
            }
            .formPage(start.isNew ? "Yeni varlık" : "Varlık", hasChanges: draft != start, startsAt: field, warning: draft.joinsPurchases(today: model.today) ? Self.joining : nil,
                      fields: fields,
                      edit: { () throws(FieldProblem) in try draft.change(today: model.today) })
        }
    }

    private var countsCash: Bool { model.ledger.cashInHand(today: model.today) != nil }

    /// What can be typed in now, from top to bottom.
    private var fields: [FormField] {
        if draft.kind == .cash { return [.name, .quantity] }
        return [.name, .quantity, .cost, .price, .dividends] + (draft.currency == .dollar ? [.rate] : [])
    }

    /// The purchases can't be brought back once they are one: only a deletion can be undone.
    private static let joining = SaveWarning(title: String(localized: "Alımlar birleştirilsin mi?"),
                                             message: String(localized: "Yazdığın alımların yerine tek bir alım geçer. Bu geri alınamaz."),
                                             button: String(localized: "Birleştir ve kaydet"))

    private var numbers: some View {
        Section {
            NumberRow(name: Text("Adet"), number: $draft.quantity, field: .quantity,
                      note: draft.purchases > 1 ? Text("\(draft.purchases) alım") : nil)
            NumberRow(name: Text("Ortalama maliyet"), number: $draft.cost, field: .cost, unit: draft.currency)
            NumberRow(name: Text("Güncel birim fiyat"), number: $draft.price, field: .price, unit: draft.currency)
            NumberRow(name: Text("Alınan temettü"), number: $draft.dividends, field: .dividends, unit: draft.currency)
        } footer: {
            VStack(alignment: .leading, spacing: Space.small) {
                if draft.joinsPurchases(today: model.today) { Text("Alımlar tek alım olarak birleşir.").quiet() }
                Text("Ortalama maliyet, bir adet için ödediğin ortalama tutardır. Temettü, bugüne kadar aldıklarının toplamıdır.").quiet()
            }
        }
    }

    private var rate: some View {
        Section {
            RateRow(rate: $draft.rate, prompt: draft.hadNoRate ? "kur bilgisi yok" : "İsteğe bağlı")
        } footer: {
            RateRow.footer
        }
    }
}

/// "Alış kuru (TL)": what a dollar cost on the day of a purchase.
struct RateRow: View {
    @Binding var rate: NumberField
    var prompt: LocalizedStringKey = "İsteğe bağlı"

    var body: some View {
        NumberRow(name: Text("Alış kuru (TL)"), number: $rate, field: .rate, unit: .lira, prompt: Text(prompt))
    }

    static var footer: Text {
        Text("Alış günündeki dolar kuru. Bilmiyorsan boş bırak: kâr yalnızca dolar olarak gösterilir.").quiet()
    }
}
