import MoneyCore
import SwiftUI

/// What the app asks before it deletes something (ADR-0025): the thing by its name, what goes with it, and a button
/// that says what it does. Afterwards the undo bar still brings it back (FR-STO-004).
struct DeleteQuestion {
    let title: String
    let message: String
    /// "Kaydı sil", never only "Sil": the button that opened the question says that already.
    let button: String

    init(_ record: LedgerTransaction, language: Language) {
        let amount = NumberFormat(language: language).price(record.amount, in: .lira)
        title = Self.title(Ledger.Deletion.name(of: record))
        message = [String(localized: "\(record.day.longText(in: language)), \(amount)."), Self.wayBack].joined(separator: " ")
        button = String(localized: "Kaydı sil")
    }

    init(_ asset: Asset) {
        title = Self.title(Ledger.Deletion.name(of: asset))
        message = asset.lots.count > 1
            ? [String(localized: "Yazdığın \(asset.lots.count) alım da silinir."), Self.wayBack].joined(separator: " ")
            : Self.wayBack
        button = String(localized: "Varlığı sil")
    }

    init(_ debt: Debt) {
        title = Self.title(Ledger.Deletion.name(of: debt))
        message = [String(localized: "\(debt.count) taksitlik plan silinir."), Self.wayBack].joined(separator: " ")
        button = String(localized: "Borcu sil")
    }

    init(_ goal: Goal) {
        title = Self.title(Ledger.Deletion.name(of: goal))
        message = Self.wayBack
        button = String(localized: "Hedefi sil")
    }

    /// For a caller that doesn't say what it deletes.
    private init() {
        title = String(localized: "Bu silinsin mi?")
        message = Self.wayBack
        button = String(localized: "Evet, sil")
    }

    static let unnamed = DeleteQuestion()

    /// No case ending on the name, so that it is right for every name.
    private static func title(_ name: String) -> String { String(localized: "\(name) silinsin mi?") }
    private static var wayBack: String { String(localized: "Sildikten hemen sonra geri alabilirsin.") }
}

extension View {
    /// iOS's own question, on the view that was tapped. Nothing happens until its button is tapped.
    func asks(_ question: DeleteQuestion, isPresented: Binding<Bool>, delete: @escaping @MainActor () -> Void) -> some View {
        confirmationDialog(Text(verbatim: question.title), isPresented: isPresented, titleVisibility: .visible) {
            Button(question.button, role: .destructive, action: delete)
            Button("Vazgeç", role: .cancel) {}
        } message: {
            Text(verbatim: question.message)
        }
    }
}
