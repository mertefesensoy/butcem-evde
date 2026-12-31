import MoneyCore
import SwiftUI

/// Borç: how much is left, how far along each plan is, and what the card will take (docs/design/screens/borc.md).
struct DebtsScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openForm) private var openForm

    var body: some View {
        NavigationStack {
            Group {
                if model.ledger.debts.isEmpty {
                    EmptyPage("Borç yok", scene: .emptyJetty,
                              text: "Kart taksitlerini ve kredilerini ekle. Taksitler, tarihi geldikçe ödenmiş sayılır.", button: "Borç ekle") {
                        openForm(.newDebt)
                    }
                    .ready(.emptyDebts)
                } else {
                    list
                }
            }
            .showsUndoBar()
            .navigationTitle("Borç")
            .tabToolbar(add: "Borç ekle") { openForm(.newDebt) }
        }
        .ready(.debts)
    }

    private var list: some View {
        let overview = model.ledger.debtOverview(today: model.today)
        let format = NumberFormat(language: model.language)
        return List {
            SampleNotice()
            Section {
                FigureHeader(Text("Kalan borç"), format.lira(overview.total), note: Text("Kalan taksitlerin toplamı")) {
                    CopyButton(text: format.lira(overview.total), name: Text("Kalan borç"))
                }
            } footer: {
                Text("Tarihi gelen taksitler ödenmiş sayılır.").quiet()
            }
            if !overview.cards.isEmpty {
                Section {
                    AmountRow(Text("Kalan toplam"), format.price(overview.cardTotal, in: .lira))
                    if let next = overview.cardPlan.first {
                        AmountRow(Text("\(next.month.name(in: model.language)) ödemesi"), format.price(next.amount, in: .lira))
                    }
                    ForEach(overview.cards) { PlanRow(status: $0) }
                } header: {
                    Text("Kredi kartı taksitleri").quiet()
                }
            }
            // Before the months: a long card plan has a row for each of them.
            plans("Krediler ve diğer borçlar", overview.others)
            if !overview.cardPlan.isEmpty {
                Section {
                    ForEach(overview.cardPlan) { payment in
                        VStack(alignment: .leading, spacing: Space.small) {
                            AmountRow(name(of: payment, in: overview.cardPlan), format.price(payment.amount, in: .lira))
                            CompareBar(share: payment.shareOfLargest, color: Palette.gider)
                        }
                    }
                } header: {
                    Text("Karta düşecek taksitler").quiet()
                } footer: {
                    Text("Bu taksitleri ayrıca gider olarak girme; kredi kartı ödemesinin içindedir.").quiet()
                }
            }
            plans("Bitenler", overview.finished)
        }
        .listSectionSpacing(.compact)
    }

    @ViewBuilder private func plans(_ title: LocalizedStringKey, _ plans: [DebtStatus]) -> some View {
        if !plans.isEmpty {
            Section {
                ForEach(plans) { PlanRow(status: $0) }
            } header: {
                Text(title).quiet()
            }
        }
    }

    /// The year stands beside the first month and beside every January. VoiceOver always hears it.
    private func name(of payment: MonthAmount, in plan: [MonthAmount]) -> Text {
        let month = payment.month, full = month.name(in: model.language)
        let hasYear = payment.id == plan.first?.id || month.number == 1
        return Text(verbatim: hasYear ? full : month.nameWithoutYear(in: model.language)).accessibilityLabel(Text(verbatim: full))
    }
}

/// A plan with its bowl. The water is the instalments already paid, so a full bowl is a debt paid off
/// (FR-LAK-003). It opens to its dates.
private struct PlanRow: View {
    let status: DebtStatus
    @Environment(AppModel.self) private var model
    @Environment(\.openForm) private var openForm
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let format = NumberFormat(language: model.language)
        let monthly = format.price(status.debt.monthly, in: .lira)
        // At the largest sizes an amount can be wider than the line. Then "TL" may go to the next one.
        let shown = typeSize.isAccessibilitySize ? monthly : monthly.unbroken
        DisclosureGroup {
            if let next = status.nextPayment {
                AmountRow(Text("Kalan taksit"), format.whole(Decimal(status.remaining)))
                AmountRow(Text("Sonraki ödeme"), next.longText(in: model.language))
            }
            AmountRow(Text("Son ödeme"), Month(status.lastPayment).name(in: model.language))
            Button("Düzenle", action: edit)
        } label: {
            GaugeRow(Text(verbatim: status.debt.name),
                     status.isFinished ? String(localized: "Bitti") : format.price(status.remainingAmount, in: .lira),
                     note: Text("\(status.paid) / \(status.debt.count) ödendi, ayda \(shown)"),
                     spokenNote: Text("\(status.debt.count) taksitin \(status.paid) tanesi ödendi, ayda \(monthly.spoken)")) {
                Bowl(level: status.level.fraction)
            }
            .modifier(DeleteAndEdit(edit: edit, question: DeleteQuestion(status.debt), copy: RowText.debt(status, language: model.language)) { model.deleteDebt(status.id) })
        }
    }

    private func edit() { openForm(.editDebt(id: status.id)) }
}
