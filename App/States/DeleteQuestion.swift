import MoneyCore
import SwiftUI

/// What the app asks before it deletes something (ADR-0025): the thing by its name, what goes with it, and a button
/// that says what it does. Afterwards the undo bar still brings it back (FR-STO-004).
struct DeleteQuestion {
    let title: String
    let message: String
    /// "Kaydı sil", never only "Sil": the button that opened the question says that already.
    let button: String
    /// For goal money, a second button that also gives the money back to money in hand (FR-CSH-006).
    private(set) var returnButton: String?

    init(_ record: LedgerTransaction, language: Language) {
        let amount = NumberFormat(language: language).price(record.amount, in: .lira)
        title = Self.title(Ledger.Deletion.name(of: record))
        message = [String(localized: "\(record.day.longText(in: language)), \(amount)."), Self.wayBack].joined(separator: " ")
        button = String(localized: "Kaydı sil")
    }

    /// - Parameter countsCash: money in hand has been started, so goal money can go back to it.
    init(_ asset: Asset, countsCash: Bool, language: Language) {
        title = Self.title(Ledger.Deletion.name(of: asset))
        if asset.isGoalCash, countsCash {
            // As exact as it was typed.
            let amount = NumberFormat(language: language).quantity(asset.quantity) + " TL"
            message = [String(localized: "\(amount) hedef hesabından çıkar."), Self.wayBack].joined(separator: " ")
            button = String(localized: "Yalnızca varlığı sil")
            returnButton = String(localized: "Eldeki paraya ekle ve sil")
            return
        }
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

    /// No case ending on the name, so that it is right for every name.
    private static func title(_ name: String) -> String { String(localized: "\(name) silinsin mi?") }
    private static var wayBack: String { String(localized: "Sildikten hemen sonra geri alabilirsin.") }
}

extension View {
    /// iOS's own question, on the view that was tapped. Nothing happens until its button is tapped.
    /// - Parameter deleteReturningMoney: what the question's second button does, if it has one.
    func asks(_ question: DeleteQuestion, isPresented: Binding<Bool>, deleteReturningMoney: (@MainActor () -> Void)? = nil,
              delete: @escaping @MainActor () -> Void) -> some View {
        confirmationDialog(Text(verbatim: question.title), isPresented: isPresented, titleVisibility: .visible) {
            if let name = question.returnButton, let deleteReturningMoney { Button(name, role: .destructive, action: deleteReturningMoney) }
            Button(question.button, role: .destructive, action: delete)
            Button("Vazgeç", role: .cancel) {}
        } message: {
            Text(verbatim: question.message)
        }
    }
}
