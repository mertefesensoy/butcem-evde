import Foundation
import MoneyCore
import Testing
import UIKit
import UniformTypeIdentifiers
@testable import Sip

@MainActor
struct QuestionAndClipboardTests {
    private let day = Day("2026-12-15")!

    // covers: FR-STO-005
    @Test func theQuestionNamesWhatIsDeleted() {
        let record = LedgerTransaction(day: day, category: TransactionCategory(.groceries), amount: 11_700)
        let question = DeleteQuestion(record, language: .turkish)
        #expect(question.title == "Market kaydı silinsin mi?")
        #expect(question.message == "15 Aralık 2026, 11.700,00 TL. Sildikten hemen sonra geri alabilirsin.")
        #expect(question.button == "Kaydı sil")
        #expect(DeleteQuestion(Goal(name: "Örnek araç")).title == "Örnek araç silinsin mi?")
        #expect(DeleteQuestion(Debt(name: "", count: 12, monthly: 100, firstPayment: day)).title == "Kredi kartı silinsin mi?")
    }

    /// The figures on the clipboard are the ones on the screen.
    // covers: FR-CPY-001
    @Test func aCopiedRecordIsOneLine() {
        var record = LedgerTransaction(day: day, category: TransactionCategory(.groceries), amount: 11_700)
        #expect(RowText.record(record, language: .turkish) == "15 Aralık 2026, Market, 11.700,00 TL")
        record.note = "pazar"
        #expect(RowText.record(record, language: .turkish) == "15 Aralık 2026, Market, 11.700,00 TL, pazar")
    }

    // covers: FR-CPY-002
    @Test func whatIsCopiedStaysHereAndExpires() throws {
        let now = Date(timeIntervalSince1970: 0)
        let options = Clipboard.options(now: now)
        #expect(options[.localOnly] as? Bool == true)
        #expect(options[.expirationDate] as? Date == now.addingTimeInterval(600))
        let board = UIPasteboard.withUniqueName()
        defer { UIPasteboard.remove(withName: board.name) }
        Clipboard.copy("214.400 TL", to: board)
        #expect(board.string == "214.400 TL")
    }

    /// Read away from the main thread, with the same answers as before.
    // covers: FR-BAK-002
    @Test func aBackupIsReadOrSaysWhyNot() async throws {
        let file = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: file) }
        let missing = await BackupFile.read(file, today: day)
        #expect(throws: AppModel.RestoreProblem.self) { try missing.get() }
        try Data("{}".utf8).write(to: file)
        #expect(await BackupFile.read(file, today: day) == .failure(.notABackup))
        let ledger = Ledger.sample(today: day)
        try Backup.write(ledger).write(to: file)
        #expect(try await BackupFile.read(file, today: day).get() == Backup.read(Backup.write(ledger), today: day))
    }
}
