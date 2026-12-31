import MoneyCore
import SwiftUI
import UniformTypeIdentifiers

/// The records as a table for Numbers or Excel (FR-EXP-001). Not a backup: it can't be read back.
struct TableSection: View {
    /// Made when the button is tapped, not every time the page is drawn.
    @State private var table: TableDocument?
    @State private var isSaving = false
    @State private var isSaved = false
    @State private var hasFailed = false
    @Environment(AppModel.self) private var model

    var body: some View {
        Section {
            Button {
                isSaved = false
                table = TableDocument(TransactionTable(model.ledger.transactions))
                isSaving = true
            } label: {
                ButtonLabel("Tablo olarak kaydet", systemImage: "tablecells")
            }
            .disabled(model.isSample || model.ledger.transactions.isEmpty)
            .fileExporter(isPresented: $isSaving, document: table, contentType: .commaSeparatedText,
                          defaultFilename: "Bütçem Evde kayıtlar \(model.today.text)") { finish($0) }
            .alert("Tablo kaydedilemedi", isPresented: $hasFailed) {
                Button("Tamam", role: .cancel) {}
            } message: {
                Text("Dosya yazılamadı. Başka bir yer seçip yeniden dene.")
            }
            if isSaved { Text("Tablo kaydedildi.").quiet() }
        } header: {
            Text("Tablo").quiet()
        } footer: {
            // Why the button is off, when it is.
            if model.isSample {
                Text("Örnek açıkken tablo kaydedilmez.").quiet()
            } else if model.ledger.transactions.isEmpty {
                Text("Aylar bölümünde henüz kayıt yok.").quiet()
            } else {
                Text("Aylar bölümündeki kayıtların, Numbers ya da Excel için. Şifreli değildir ve yedek yerine geçmez.").quiet()
            }
        }
    }

    private func finish(_ result: Result<URL, any Error>) {
        switch result {
        case .success:
            isSaved = true
            AccessibilityNotification.Announcement(String(localized: "Tablo kaydedildi.")).post()
        case .failure(let error as CocoaError) where error.code == .userCancelled: break
        case .failure: hasFailed = true
        }
    }
}

struct TableDocument: FileDocument {
    static let readableContentTypes = [UTType.commaSeparatedText]
    let data: Data

    init(_ table: TransactionTable) { data = table.data }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        self.data = data
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}
