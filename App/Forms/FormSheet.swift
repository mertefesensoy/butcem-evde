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
        case asset(AssetDraft, id: String?, startsAt: FormField?)
        case purchase(PurchaseDraft)
        case prices(PricesDraft)
        case debt(DebtDraft)
        case goal(GoalDraft)
        case assetTarget(NumberField)
        case cashInHand(Ledger, today: Day)
        case settings
        /// Only for its picture: a restore starts in the settings, with a file.
        case restore(RestorePlan)
        /// The record is gone.
        case nothing
    }
    @State private var page: Page
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    init(_ route: FormRoute, in ledger: Ledger, today: Day) {
        let input = NumberInput.keypad
        let asset = { (id: String) in ledger.assets.first { $0.id == id } }
        let page: Page? = switch route {
        case .newRecord(let kind, day: let day):
            .transaction(TransactionDraft(new: kind, day: day ?? today, input: input))
        case .editRecord(let id):
            ledger.transactions.first { $0.id == id }.map { .transaction(TransactionDraft($0, input: input)) }
        case .newAsset(let kind, inGoalAccount: let inGoalAccount):
            .asset(AssetDraft(new: kind, inGoalAccount: inGoalAccount, input: input), id: nil, startsAt: .name)
        case .editAsset(let id, atRate: let atRate):
            asset(id).map { .asset(AssetDraft($0, input: input), id: id, startsAt: atRate ? .rate : nil) }
        case .purchase(let id):
            asset(id).map { .purchase(PurchaseDraft($0, today: today, input: input)) }
        case .prices:
            .prices(PricesDraft(ledger, input: input))
        case .assetGoal:
            .assetTarget(NumberField(ledger.settings.assetTarget, input: input))
        case .cashInHand:
            .cashInHand(ledger, today: today)
        case .newDebt:
            .debt(DebtDraft(newOn: today, input: input))
        case .editDebt(let id):
            ledger.debts.first { $0.id == id }.map { .debt(DebtDraft($0, input: input)) }
        case .goal(id: nil):
            .goal(GoalDraft(nil, input: input))
        case .goal(id: Goal.mainID):
            .goal(GoalDraft(ledger.goal, input: input))
        case .goal(let id):
            ledger.extraGoals.first { $0.id == id }.map { .goal(GoalDraft($0, input: input)) }
        case .settings:
            .settings
        case .restore:
            OpenedForm.pictureOfRestore(today: today)
        }
        _page = State(initialValue: page ?? .nothing)
    }

    var body: some View {
        switch page {
        case .transaction(let draft) where draft.isNew:
            TransactionForm(draft, showsAll: LaunchOptions.current.sheet == .categories).ready(.newRecord)
        case .transaction(let draft):
            TransactionForm(draft).ready(.editRecord)
        case .asset(let draft, id: nil, startsAt: let field):
            AssetForm(draft, startsAt: field).ready(.newAsset)
        case .asset(let draft, id: let id, startsAt: let field):
            AssetForm(draft, id: id, startsAt: field).ready(.editAsset)
        case .purchase(let draft):
            PurchaseForm(draft).ready(.purchase)
        case .prices(let draft):
            PricesForm(draft).ready(.prices)
        case .debt(let draft) where draft.original == nil:
            DebtForm(draft).ready(.newDebt)
        case .debt(let draft):
            DebtForm(draft).ready(.editDebt)
        case .goal(let draft):
            GoalForm(draft).ready(.goalForm)
        case .assetTarget(let target):
            AssetTargetForm(target).ready(.assetGoal)
        case .cashInHand(let ledger, today: let today):
            CashInHandForm(ledger, today: today).ready(.cashInHand)
        case .settings:
            SettingsScreen().ready(.settings)
        case .restore(let plan):
            RestoreSheet(plan, fileName: model.backupFileName, language: model.language).ready(.restore)
        case .nothing:
            Color.clear.task { dismiss() }
        }
    }

    private static func pictureOfRestore(today: Day) -> Page? {
        #if DEBUG
        return RestorePlan.example(today: today).map { .restore($0) }
        #else
        return nil
        #endif
    }
}
