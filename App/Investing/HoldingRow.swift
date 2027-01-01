import MoneyCore
import SwiftUI

/// An asset with its value and gain; it opens to its figures. Cash has nothing to open, so a tap edits it.
struct HoldingRow: View {
    let holding: Holding
    @Environment(AppModel.self) private var model
    @Environment(\.openForm) private var openForm

    private var asset: Asset { holding.asset }
    private var format: NumberFormat { NumberFormat(language: model.language) }

    var body: some View {
        if asset.kind == .cash {
            Button(action: edit) { title.contentShape(Rectangle()) }.buttonStyle(.plain).modifier(actions)
        } else {
            DisclosureGroup { details } label: { title.modifier(actions) }
        }
    }

    private var actions: DeleteAndEdit {
        DeleteAndEdit(edit: edit, question: DeleteQuestion(asset, countsCash: false, language: model.language), copy: RowText.holding(holding, language: model.language)) { model.deleteAsset(asset.id) }
    }
    private func edit() { openForm(.editAsset(id: asset.id)) }

    private var title: some View {
        SymbolRow(asset.kind.drawing, bead: asset.kind.bead) {
            AmountRow(name, holding.missingRate == .today ? String(localized: "kur bilgisi yok") : format.lira(holding.value),
                      note: asset.kind == .cash ? nil : note)
        }
    }

    /// Cash opens its form at a tap, so its name has the colour of a button.
    private var name: Text {
        let name = Text(verbatim: asset.name)
        return asset.kind == .cash ? name.foregroundStyle(Palette.gol) : name
    }

    /// The gain keeps its colour inside the quiet line; its sign says the same.
    private var note: Text {
        func colored(_ share: Decimal) -> Text {
            Text(verbatim: format.percent(share, signed: true)).foregroundStyle(share < 0 ? Palette.kotu : Palette.gelir)
        }
        if holding.missingRate == .purchase, let share = holding.ownGainRatio {
            return Text("kur bilgisi yok · dolar olarak \(colored(share))")
        }
        guard let share = holding.missingRate == .today ? holding.ownGainRatio : holding.gainRatio else {
            return Text(verbatim: asset.kind.label)
        }
        if asset.kind == .crypto { return colored(share) }
        if let target = holding.targetShare, holding.missingRate == nil {
            return Text("\(colored(share)) · hedefin \(format.percent(target)) kadarı")
        }
        return Text("\(colored(share)) · \(asset.kind.label)")
    }

    // MARK: Opened

    @ViewBuilder private var details: some View {
        AmountRow(Text("Adet"), format.quantity(asset.quantity))
        AmountRow(Text("Fiyat"), format.price(asset.price, in: asset.currency),
                  note: asset.priceDay.map { Text(verbatim: $0.longText(in: model.language)) })
        AmountRow(Text("Ortalama maliyet"), format.price(asset.averageCost, in: asset.currency))
        if holding.missingRate == nil, let cost = holding.cost, let gain = holding.gain {
            AmountRow(Text("Toplam maliyet"), format.lira(cost))
            AmountRow(Text("Kâr / zarar"), format.signedLira(gain),
                      note: asset.currency == .dollar ? Text("Dolar olarak \(ownGain)") : nil, tone: Palette.tone(gain))
        } else {
            AmountRow(Text("Toplam maliyet"), format.amount(holding.ownCost, in: asset.currency))
            // The share stands under it: on one line both are shrunk to half at the largest text.
            AmountRow(Text("Kâr / zarar"), format.signedAmount(holding.ownGain, in: asset.currency),
                      note: holding.ownGainRatio.map { Text(verbatim: format.percent($0, signed: true)) }, tone: Palette.tone(holding.ownGain))
        }
        if holding.missingRate == .purchase {
            MissingNote(Text("Alış kuru yazılmamış, bu yüzden lira kârı bilinmiyor."))
            Button("Alış kurunu yaz") { openForm(.editAsset(id: asset.id, atRate: true)) }
        }
        if asset.dividends > 0 {
            AmountRow(Text("Alınan temettü"), format.amount(asset.dividends, in: asset.currency))
        }
        Button("Alım ekle") { openForm(.purchase(assetID: asset.id)) }
        Button("Düzenle", action: edit)
    }

    /// "-180 USD (-%16,7)", in the asset's own currency, for the note under a gain in lira.
    private var ownGain: String {
        let amount = format.signedAmount(holding.ownGain, in: asset.currency)
        guard let share = holding.ownGainRatio else { return amount }
        return "\(amount) (\(format.percent(share, signed: true)))"
    }
}
