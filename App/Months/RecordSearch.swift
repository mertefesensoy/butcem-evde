import MoneyCore
import SwiftUI

/// What a search over the records found (FR-TRX-007). The words belong to the records: the page never shows what was
/// found for other words.
struct RecordSearch: Equatable, Sendable {
    let words: String
    let records: [LedgerTransaction]

    /// How many there are, in the words of the page. The page changes far from the field, so VoiceOver is told.
    var spoken: String {
        records.isEmpty ? String(localized: "“\(words)” ile eşleşen kayıt yok.") : String(localized: "\(records.count) kayıt")
    }

    /// What has to change for a new search.
    struct Question: Equatable {
        let words: String
        let ledger: Ledger
    }

    /// Searches after a pause in typing, beside the main thread. A record that changes under the same words shows at once.
    /// Nil when there is nothing to search for, or when the next letter came first.
    static func answer(_ question: Question, after former: RecordSearch?, language: Language) async -> RecordSearch? {
        guard !question.words.isEmpty else { return nil }
        if let former, former.words != question.words { try? await Task.sleep(for: .milliseconds(200)) }
        guard !Task.isCancelled else { return nil }
        let records = await Task.detached(priority: .userInitiated) {
            question.ledger.transactions(matching: question.words, language: language) { $0.label }
        }.value
        return Task.isCancelled ? nil : RecordSearch(words: question.words, records: records)
    }
}

/// The records that were found, in place of the months.
struct FoundRecords: View {
    let search: RecordSearch

    var body: some View {
        Section {
            if search.records.isEmpty {
                Text("“\(search.words)” ile eşleşen kayıt yok.")
            } else {
                ForEach(search.records) { FoundRow(record: $0) }
            }
        } header: {
            if !search.records.isEmpty { Text("\(search.records.count) kayıt").quiet() }
        } footer: {
            if search.records.isEmpty { Text("Kategori, not, gün, ay, yıl ya da tutarın başını yazabilirsin.").quiet() }
        }
    }
}

/// As a record on its month's page, but with the category's name and the whole date. What is teal opens the record.
private struct FoundRow: View {
    let record: LedgerTransaction
    @Environment(AppModel.self) private var model
    @Environment(\.openForm) private var openForm

    var body: some View {
        let day = record.day.longText(in: model.language)
        Button(action: edit) {
            SymbolRow(record.category.drawing, bead: record.kind.bead) {
                AmountRow(Text(verbatim: record.category.label).foregroundStyle(Palette.gol), NumberFormat(language: model.language).price(record.amount, in: .lira),
                          note: Text(verbatim: record.note.isEmpty ? day : "\(day) · \(record.note)"),
                          spokenNote: Text(verbatim: record.note.isEmpty ? day : "\(day), \(record.note)"))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .modifier(DeleteAndEdit(edit: edit, question: DeleteQuestion(record, language: model.language),
                                copy: RowText.record(record, language: model.language)) { model.deleteTransaction(record.id) })
    }

    private func edit() { openForm(.editRecord(id: record.id)) }
}
