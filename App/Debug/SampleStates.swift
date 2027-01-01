import MoneyCore

extension AppSheet {
    /// Puts the sample into the state that this screen shows, for its picture and its audit. Only the sample, which is
    /// never written; for every other ledger, and in a release build, it does nothing.
    @MainActor func prepare(_ model: AppModel) {
        #if DEBUG
        guard model.isSample else { return }
        let today = model.today
        switch self {
        case .emptySummary, .emptyMonths, .emptyInvesting, .emptyGoal, .emptyDebts: model.change { $0 = Ledger() }
        case .undecidedCash: model.change { $0.settings.openingCash = nil }
        case .cashBelowZero: model.change { $0.setCashInHand(-12_400, today: today) }
        case .investedMoney:
            let record = LedgerTransaction(day: today, kind: .investment, category: TransactionCategory(.stockPurchase), amount: 10_000)
            if model.change({ $0.put(record) }) { model.offerAsset(for: record) }
        default: break
        }
        #endif
    }
}
