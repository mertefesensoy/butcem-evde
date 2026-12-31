import MoneyCore
import SwiftUI

/// Yatırım: what it is worth, what it brought, and today's prices (docs/design/screens/yatirim.md).
struct InvestingScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openForm) private var openForm

    var body: some View {
        NavigationStack {
            Group {
                if model.ledger.assets.isEmpty {
                    EmptyPage("Henüz varlık yok", scene: .plant,
                              text: "Hisse, altın, fon, döviz, kripto ve nakit varlıklarını ekle.", button: "Varlık ekle", action: add)
                        .ready(.emptyInvesting)
                } else {
                    list.listSectionSpacing(.compact)
                }
            }
            .showsUndoBar()
            .navigationTitle("Yatırım")
            .tabToolbar(add: "Varlık ekle", action: add)
        }
        .ready(.investing)
    }

    private func add() { openForm(.newAsset(.stock)) }

    private var list: some View {
        let ledger = model.ledger
        let format = NumberFormat(language: model.language)
        let portfolio = ledger.portfolio, crypto = ledger.holdings(of: .crypto), cash = ledger.holdings(of: .cash)
        let uncounted = ledger.allHoldings.holdings.filter { $0.missingRate == .today }.count
        return List {
            SampleNotice()
            Section {
                FigureHeader(portfolio.holdings.contains { $0.missingRate == .today } ? Text("Portföy, eksik") : Text("Portföy"),
                             format.lira(portfolio.value), note: Text("Kripto, nakit ve hedef hesabı hariç")) {
                    CopyButton(text: format.lira(portfolio.value), name: Text("Portföy"))
                }
                if !portfolio.isEmpty { totalReturn(of: portfolio, format) }
            }
            if uncounted > 0 {
                Section {
                    MissingNote(Text("Dolarla tuttuğun \(uncounted) varlık sayılmadı: dolar kuru yazılmamış."))
                    Button("Dolar kurunu yaz") { openForm(.prices) }
                }
            }
            Section {
                Button { openForm(.prices) } label: {
                    AmountRow(Text("Fiyatları güncelle").foregroundStyle(Palette.gol), "",
                              note: ledger.assets.compactMap(\.priceDay).min().map { Text("En eski fiyat \($0.longText(in: model.language))") })
                }
                Button { openForm(.assetGoal) } label: {
                    AmountRow(Text("Varlık başına hedef").foregroundStyle(Palette.gol),
                              ledger.settings.assetTarget > 0 ? format.lira(ledger.settings.assetTarget) : String(localized: "Yok"))
                }
            }
            holdings("Varlıklar", portfolio, isLast: crypto.isEmpty && cash.isEmpty)
            if let target = portfolio.target, let share = portfolio.targetShare {
                Section {
                    let text = "\(format.whole(portfolio.value)) / \(format.lira(target))"
                    // A slash is read as a division.
                    let spoken = Text("Hedef \(format.lira(target).spoken), şu an \(format.lira(portfolio.value).spoken)")
                    VStack(alignment: .leading, spacing: Space.small) {
                        AmountRow(Text(verbatim: text).accessibilityLabel(spoken), format.percent(share))
                        ProgressView(value: min(1, max(0, share.drawable))).tint(Palette.yatirim).accessibilityHidden(true)
                    }
                } header: {
                    Text("Varlık hedeflerine ilerleme").quiet()
                } footer: {
                    Text("\(portfolio.holdings.count) varlık, varlık başına \(format.lira(ledger.settings.assetTarget).unbroken)").quiet()
                }
            }
            holdings("Kripto", crypto, isLast: cash.isEmpty)
            holdings("Nakit", cash, isLast: true)
        }
    }

    @ViewBuilder private func totalReturn(of portfolio: HoldingGroup, _ format: NumberFormat) -> some View {
        if portfolio.hasNoReturn {
            AmountRow(Text("Toplam getiri"), "", note: Text("kur bilgisi yok"))
        } else {
            AmountRow(portfolio.isPartial ? Text("Toplam getiri, eksik") : Text("Toplam getiri"), format.signedLira(portfolio.totalReturn),
                      note: portfolio.isPartial ? Text("\(portfolio.leftOut) varlık sayılmadı: kur bilgisi yok.") : Text("Temettü dahil"),
                      tone: Palette.tone(portfolio.totalReturn))
        }
    }

    @ViewBuilder private func holdings(_ title: LocalizedStringKey, _ group: HoldingGroup, isLast: Bool) -> some View {
        let hasGoalAccount = !model.ledger.goalAccount.isEmpty
        if !group.isEmpty {
            Section {
                ForEach(group.holdings) { HoldingRow(holding: $0) }
            } header: {
                Text(title).quiet()
            } footer: {
                if isLast && hasGoalAccount { Text("Hedef hesabındaki varlıklar Hedef sekmesinde.").quiet() }
            }
        }
    }
}
