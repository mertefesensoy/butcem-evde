import MoneyCore
import SwiftUI

/// Every form and sheet that more than one screen can open. A screen asks for one with
/// `@Environment(\.openForm)` and never knows what the form looks like; `FormSheet` draws it.
/// "Para ekle" isn't here: it opens on top of the lake, so Hedef shows it itself.
enum FormRoute: Hashable, Identifiable {
    /// Without a day it starts on today. A month's page passes `ledger.newRecordDay(in:today:)`.
    case newRecord(TransactionKind, day: Day? = nil)
    case editRecord(id: String)
    /// From Hedef the asset belongs to the goal account from the start.
    case newAsset(AssetKind, inGoalAccount: Bool = false)
    /// `atRate` starts at the purchase rate, for a dollar asset that has none.
    case editAsset(id: String, atRate: Bool = false)
    case purchase(assetID: String)
    case prices
    case assetGoal
    /// "Şu an elinde ne kadar var?"
    case cashInHand
    case newDebt
    case editDebt(id: String)
    /// The main goal or a further one; nil for a new further goal.
    case goal(id: String?)
    case settings
    case restore

    var id: Self { self }

    /// The form that `-sheet` asks for, opened on the first record that fits. Nil when the name belongs
    /// to a page or a state that a screen shows by itself.
    init?(_ sheet: AppSheet, in ledger: Ledger) {
        switch sheet {
        case .newRecord, .categories: self = .newRecord(.spending)
        case .editRecord:
            guard let record = ledger.transactions.last else { return nil }
            self = .editRecord(id: record.id)
        case .newAsset: self = .newAsset(.stock)
        case .editAsset:
            guard let asset = ledger.assets.first(where: { $0.currency == .dollar }) ?? ledger.assets.first else { return nil }
            self = .editAsset(id: asset.id)
        case .purchase:
            guard let asset = ledger.assets.first(where: { $0.currency == .dollar }) ?? ledger.assets.first else { return nil }
            self = .purchase(assetID: asset.id)
        case .prices: self = .prices
        case .assetGoal: self = .assetGoal
        case .cashInHand: self = .cashInHand
        case .newDebt: self = .newDebt
        case .editDebt:
            guard let debt = ledger.debts.first else { return nil }
            self = .editDebt(id: debt.id)
        case .goalForm: self = .goal(id: Goal.mainID)
        case .settings: self = .settings
        case .restore: self = .restore
        case .month, .search, .addMoney, .goalDetails, .lock, .cover, .damagedFile, .lockedPhone, .widgets,
             .undecidedCash, .cashBelowZero, .investedMoney, .emptySummary, .emptyMonths, .emptyInvesting, .emptyGoal,
             .emptyDebts, .loading: return nil
        }
    }
}

/// `openForm(.newRecord(.spending))` from any screen inside `RootView`.
struct OpenForm: Sendable {
    let action: @MainActor (FormRoute) -> Void

    @MainActor func callAsFunction(_ route: FormRoute) { action(route) }
}

private struct OpenFormKey: EnvironmentKey {
    static let defaultValue = OpenForm { _ in }
}

extension EnvironmentValues {
    var openForm: OpenForm {
        get { self[OpenFormKey.self] }
        set { self[OpenFormKey.self] = newValue }
    }
}
