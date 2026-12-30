import MoneyCore
import SwiftUI

/// Draws the form for a route, inside a sheet.
struct FormSheet: View {
    let route: FormRoute
    @Environment(AppModel.self) private var model

    var body: some View { OpenedForm(route, in: model.ledger, today: model.today) }
}

/// A form keeps what it was opened with. If it looked its record up again, deleting the record would empty
/// the sheet while it is still closing.
private struct OpenedForm: View {
    private enum Page {
        case transaction(TransactionDraft)
        /// The record is gone, or the form isn't built yet.
        case nothing
    }
    @State private var page: Page
    @Environment(\.dismiss) private var dismiss

    init(_ route: FormRoute, in ledger: Ledger, today: Day) {
        let input = NumberInput.keypad
        let page: Page = switch route {
        case .newRecord(let kind, day: let day):
            .transaction(TransactionDraft(new: kind, day: day ?? today, input: input))
        case .editRecord(let id):
            ledger.transactions.first { $0.id == id }.map { Page.transaction(TransactionDraft($0, input: input)) } ?? .nothing
        case .newAsset, .editAsset, .purchase, .prices, .assetGoal, .newDebt, .editDebt, .goal, .settings, .restore:
            .nothing
        }
        _page = State(initialValue: page)
    }

    var body: some View {
        switch page {
        case .transaction(let draft) where draft.isNew:
            TransactionForm(draft, showsAll: LaunchOptions.current.sheet == .categories).ready(.newRecord)
        case .transaction(let draft):
            TransactionForm(draft).ready(.editRecord)
        case .nothing:
            Color.clear.task { dismiss() }
        }
    }
}
