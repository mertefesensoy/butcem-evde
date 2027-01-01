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
        .ready(.undecidedCash, when: cash == nil)
        .ready(.cashBelowZero, when: (cash ?? 0) < 0)
        .ready(.investedMoney, when: model.offeredInvestment != nil)
        // The tab view's tint is only for the tab's label: `AppTab.labelTint`.
        .tint(Palette.gol)
    }

    private var cash: Decimal? { model.ledger.cashInHand(today: model.today) }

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

        // Once money in hand is counted, also at exactly 0: the widget says "0 TL" then too.
        if net.cash != nil || net.lake != .nothingYet || uncounted > 0 {
            Section {
                NetWorthLake(net: net, isPartial: uncounted > 0, language: model.language)
                    .listRowInsets(EdgeInsets())
            }
        }
        if net.cash == nil { choices }
        if uncounted > 0 {
            Section {
                MissingNote(Text("Dolarla tuttuğun \(uncounted) varlık sayılmadı: dolar kuru yazılmamış."))
                Button("Dolar kurunu yaz") { openForm(.prices) }
            }
        }
        if net.cash != nil || !net.parts.isEmpty || net.goalAccount != nil || net.debt > 0 {
            Section {
                NetWorthParts(net: net, goalName: ledger.goal.name, language: model.language) { openForm(.cashInHand) }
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

extension SummaryScreen {
    /// For records from before there was "Eldeki para" (FR-CSH-003). Net worth stays as it was until one is chosen, and
    /// the second choice shows first what it would lead to.
    private var choices: some View {
        let format = NumberFormat(language: model.language), ledger = model.ledger
        return Section {
            Button("Elindeki tutarı yaz") { openForm(.cashInHand) }
            Button { model.change { $0.countCashFromRecords() } } label: {
                AmountRow(Text("Kayıtlarından hesapla").foregroundStyle(Palette.gol), format.lira(ledger.cashFromRecords(today: model.today))).contentShape(Rectangle())
            }
            .foregroundStyle(Color.primary)
        } header: {
            Text("Eldeki para").quiet()
        } footer: {
            VStack(alignment: .leading, spacing: Space.small) {
                Text("Net varlığın şimdilik yalnızca varlıklarını ve borçlarını sayar. Birini seçene kadar hiçbir tutar değişmez.").quiet()
                Text("Kayıtlarından hesaplarsan, ilk kaydından önce elinde para olmadığı varsayılır.").quiet()
                if ledger.goalCash > 0 { Text("Hedefe ayırdığın \(format.lira(ledger.goalCash)) bu tutardan düşüldü.").quiet() }
                if ledger.assets.contains(where: { $0.kind == .cash && !$0.inGoalAccount }) {
                    Text("Maaş hesabını Nakit varlık olarak eklediysen, kayıtlarından hesaplamadan önce onu sil; yoksa iki kez sayılır.").quiet()
                }
            }
        }
    }
}

/// The groups that add up to net worth, and the debt that is taken off.
private struct NetWorthParts: View {
    let net: NetWorth
    let goalName: String
    let language: Language
    let writeCash: @MainActor () -> Void

    var body: some View {
        let format = NumberFormat(language: language)
        if let cash = net.cash {
            Button(action: writeCash) {
                // A tap opens the question, so the name has the colour of a button.
                SymbolRow(.pocketMoney) {
                    AmountRow(Text("Eldeki para").foregroundStyle(Palette.gol), format.lira(cash), tone: cash < 0 ? Palette.kotu : .primary)
                }
                .contentShape(Rectangle())
            }
            .foregroundStyle(Color.primary)
            if cash < 0 {
                MissingNote(Text("Elinde olandan fazlası çıkmış görünüyor. Başlangıçtaki paranı ya da bir gelirini yazmamış olabilirsin."))
                Button("Elindeki tutarı yaz", action: writeCash)
            }
        }
        ForEach(net.parts) { part in
            SymbolRow(part.kind.drawing, bead: part.kind.bead) { AmountRow(Text(verbatim: part.kind.label), format.lira(part.value)) }
        }
        if let goalAccount = net.goalAccount {
            SymbolRow(.goal) { AmountRow(goalName.isEmpty ? Text("Hedef hesabı") : Text("\(goalName) hesabı"), format.lira(goalAccount)) }
        }
        if net.debt > 0 {
            SymbolRow(.cardPayment, bead: Palette.kotu) { AmountRow(Text("Kalan borç"), format.lira(-net.debt), tone: Palette.kotu) }
        }
    }
}
