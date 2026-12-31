import MoneyCore
import SwiftUI

/// Özet: what is owned once the instalments are paid, and what this month left (docs/design/screens/ozet.md).
struct SummaryScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openForm) private var openForm

    var body: some View {
        NavigationStack {
            List {
                SampleNotice()
                if model.ledger.isEmpty { start } else { figures }
            }
            .listSectionSpacing(.compact)
            .showsUndoBar()
            .navigationTitle("Özet")
            .tabToolbar(add: "Kayıt ekle") { openForm(.newRecord(.spending)) }
        }
        .ready(.summary)
        .ready(.emptySummary, when: model.ledger.isEmpty)
        // The tab view's tint is only for the tab's label: `AppTab.labelTint`.
        .tint(Palette.gol)
    }

    // MARK: Empty

    @ViewBuilder private var start: some View {
        Section {
            SceneImage(.house).frame(maxWidth: .infinity)
        }
        .listRowBackground(Color.clear)
        .listRowInsets(EdgeInsets())
        Section {
            Button("İlk kaydı ekle") { openForm(.newRecord(.spending)) }
            Button("Varlık ekle") { openForm(.newAsset(.stock)) }
            Button("Borç ekle") { openForm(.newDebt) }
        } header: {
            Text("Buradan başla").quiet()
        } footer: {
            VStack(alignment: .leading, spacing: Space.small) {
                Text("Net varlığın, tasarruf oranın ve kalan borcun yazdıklarından hesaplanır.").quiet()
                // The second meaning of the name's "Evde". It goes if the app ever gets a network or an account.
                Text("Yazdıkların evde kalır: uygulama internete bağlanmaz, hesap istemez.").quiet()
            }
        }
        if !model.isSample {
            Section {
                Button("Örnek verilerle gez") { model.openSample() }
            } footer: {
                Text("Örnek veriler uydurmadır ve kaydedilmez.").quiet()
            }
        }
    }

    // MARK: Figures

    @ViewBuilder private var figures: some View {
        let ledger = model.ledger
        let net = ledger.netWorth(today: model.today)
        // Added up once for all three.
        let months = ledger.months(today: model.today)
        let month = months.thisMonth(today: model.today)
        let years = months.lastTwoYears
        let uncounted = ledger.allHoldings.holdings.filter { $0.missingRate == .today }.count

        if net.lake != .nothingYet || uncounted > 0 {
            Section {
                NetWorthLake(net: net, isPartial: uncounted > 0, language: model.language)
                    .listRowInsets(EdgeInsets())
            }
        }
        if uncounted > 0 {
            Section {
                MissingNote(Text("Dolarla tuttuğun \(uncounted) varlık sayılmadı: dolar kuru yazılmamış."))
                Button("Dolar kurunu yaz") { openForm(.prices) }
            }
        }
        if !net.parts.isEmpty || net.goalAccount != nil || net.owed > 0 {
            Section {
                NetWorthParts(net: net, goalName: ledger.goal.name, language: model.language)
            } header: {
                Text("Nelerden oluşuyor?").quiet()
            }
        }
        Section {
            if month.hasRecords {
                MonthFigures(summary: month, language: model.language)
            } else {
                Text("Bu ayda kayıt yok.")
            }
        } header: {
            Text(verbatim: month.month.name(in: model.language)).quiet()
        } footer: {
            SavingsNote(summary: month)
        }
        if !ledger.transactions.isEmpty {
            Section {
                TwelveMonthsChart(months: months.lastTwelve(today: model.today), language: model.language)
            } header: {
                Text("Son 12 ay (TL)").quiet()
            }
        }
        if !years.isEmpty {
            Section {
                YearComparison(years: years, language: model.language)
            } header: {
                years.count > 1 ? Text("Yıllık karşılaştırma").quiet() : Text("\(String(years[0].year)) yılı").quiet()
            } footer: {
                Text("Ortalamalar, kayıt girdiğin ay sayısına bölünür.").quiet()
            }
        }
    }
}

/// The groups that add up to net worth, and the debt that is taken off.
private struct NetWorthParts: View {
    let net: NetWorth
    let goalName: String
    let language: Language

    var body: some View {
        let format = NumberFormat(language: language)
        ForEach(net.parts) { part in
            SymbolRow(part.kind.drawing, bead: part.kind.bead) { AmountRow(Text(verbatim: part.kind.label), format.lira(part.value)) }
        }
        if let goalAccount = net.goalAccount {
            SymbolRow(.goal) { AmountRow(goalName.isEmpty ? Text("Hedef hesabı") : Text("\(goalName) hesabı"), format.lira(goalAccount)) }
        }
        if net.owed > 0 {
            SymbolRow(.cardPayment, bead: Palette.kotu) { AmountRow(Text("Kalan borç"), format.lira(-net.owed), tone: Palette.kotu) }
        }
    }
}
