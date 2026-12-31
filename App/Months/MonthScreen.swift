import MoneyCore
import SwiftUI

/// One month: what it left, its figures, and its categories with their records.
struct MonthScreen: View {
    let month: Month
    @Environment(AppModel.self) private var model
    @Environment(\.openForm) private var openForm

    var body: some View {
        let format = NumberFormat(language: model.language)
        let summary = model.ledger.summary(of: month)
        List {
            SampleNotice()
            if summary.hasRecords {
                Section {
                    FigureHeader(Text("Ay sonucu"), format.signedLira(summary.left), note: Text("Gelirden gider çıkınca kalan")) {
                        CopyButton(text: format.signedLira(summary.left), name: Text("Ay sonucu"))
                    }
                }
                Section { MonthFigures(summary: summary, language: model.language) } footer: { SavingsNote(summary: summary) }
                CategorySection(title: "Giderler", totals: totals([.spending]), hasBars: true)
                CategorySection(title: "Gelirler", totals: totals([.income]))
                CategorySection(title: "Yatırımlar", totals: totals([.investment]))
                CategorySection(title: "Diğer hareketler", totals: totals(TransactionKind.uncounted),
                                footer: "Bunlar gelir, gider ve yatırım toplamlarına katılmaz.")
            } else {
                Section {
                    Text("Bu ayda kayıt yok.")
                    Button("Kayıt ekle", action: add)
                }
            }
        }
        .listSectionSpacing(.compact)
        .showsUndoBar()
        .navigationTitle(Text(verbatim: month.name(in: model.language)))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Kayıt ekle", systemImage: "plus", action: add)
            }
        }
        .ready(.month)
    }

    private func totals(_ kinds: [TransactionKind]) -> [CategoryTotal] { model.ledger.categories(in: month, kinds: kinds) }

    private func add() {
        openForm(.newRecord(.spending, day: model.ledger.newRecordDay(in: month, today: model.today)))
    }
}

/// The savings-rate bowl and the month's three totals. Özet shows the same rows for this month.
struct MonthFigures: View {
    let summary: MonthSummary
    let language: Language

    var body: some View {
        let format = NumberFormat(language: language)
        switch summary.savingsBowl {
        case .noIncome:
            AmountRow(Text("Tasarruf oranı"), "", note: Text("Gelir yazılmamış"))
        case .overspent(let rate):
            GaugeRow(Text("Tasarruf oranı"), format.percent(rate)) { Bowl(level: 0) }
        case .water(let level):
            GaugeRow(Text("Tasarruf oranı"), format.progress(level)) { Bowl(level: level.fraction) }
        }
        AmountRow(Text("Gelir"), format.lira(summary.income), dot: Palette.gelir)
        AmountRow(Text("Gider"), format.lira(summary.spending), dot: Palette.gider)
        AmountRow(Text("Yatırım"), format.lira(summary.investment), dot: Palette.yatirim)
    }
}

/// What the savings rate is, under the figures that show one. Investing isn't spending (FR-TRX-003).
struct SavingsNote: View {
    let summary: MonthSummary

    var body: some View {
        if summary.savingsRate != nil {
            Text("Tasarruf oranı, gelirinin harcamadığın payıdır; yatırımların harcama sayılmaz.").quiet()
        }
    }
}

/// A month's categories of one kind, largest first. Each opens to its records.
private struct CategorySection: View {
    let title: LocalizedStringKey
    let totals: [CategoryTotal]
    var hasBars = false
    var footer: LocalizedStringKey?
    @Environment(AppModel.self) private var model

    var body: some View {
        if !totals.isEmpty {
            Section {
                ForEach(totals) { total in
                    DisclosureGroup {
                        ForEach(total.transactions) { RecordRow(record: $0) }
                    } label: {
                        SymbolRow(total.category.drawing, bead: total.transactions.first?.kind.bead ?? Palette.halka) {
                            VStack(alignment: .leading, spacing: Space.small) {
                                AmountRow(Text(verbatim: total.category.label), NumberFormat(language: model.language).lira(total.total))
                                if hasBars { CompareBar(share: total.shareOfLargest, color: Palette.gider) }
                            }
                        }
                    }
                }
            } header: {
                Text(title).quiet()
            } footer: {
                if let footer { Text(footer).quiet() }
            }
        }
    }
}

/// A tap edits, a swipe asks and deletes, and the undo bar brings it back (FR-STO-004).
private struct RecordRow: View {
    let record: LedgerTransaction
    @Environment(AppModel.self) private var model
    @Environment(\.openForm) private var openForm

    var body: some View {
        Button(action: edit) {
            AmountRow(Text(verbatim: record.day.shortText(in: model.language)).foregroundStyle(Palette.gol),
                      NumberFormat(language: model.language).price(record.amount, in: .lira),
                      note: record.note.isEmpty ? nil : Text(verbatim: record.note))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .modifier(DeleteAndEdit(edit: edit, question: DeleteQuestion(record, language: model.language),
                                copy: RowText.record(record, language: model.language)) { model.deleteTransaction(record.id) })
    }

    private func edit() { openForm(.editRecord(id: record.id)) }
}
