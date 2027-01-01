import Foundation
import MoneyCore

/// What the preview of a restore says, line by line (FR-BAK-002).
struct RestoreSummary: Equatable {
    /// Something that would change, with the first of its fields that differs and how many more do.
    struct Line: Equatable, Identifiable {
        let id: String
        let name: String
        /// The day of a transaction, which tells one "Market" from another. Nil when the day itself is what changes.
        var day: String?
        let now: String
        let backup: String
        var moreFields = 0
    }

    let added: Int, replaced: Int, unchanged: Int
    /// The first twenty of the records that would be replaced.
    let records: [Line]
    let settings: [Line]
    let repairs: Int
    /// Everything in the backup is here already.
    let isEmpty: Bool

    var total: Int { added + replaced + unchanged }
    /// How many replaced records aren't in `records`.
    var more: Int { replaced - records.count }

    static let longestList = 20

    init(_ plan: RestorePlan, language: Language) {
        let write = Writer(format: NumberFormat(language: language), language: language)
        added = plan.transactions.added.count + plan.assets.added.count + plan.debts.added.count + plan.goals.added.count
        unchanged = plan.transactions.unchanged + plan.assets.unchanged + plan.debts.unchanged + plan.goals.unchanged
        var lines = plan.transactions.replaced.map { write.line($0.old, $0.new) }
        lines += plan.assets.replaced.map { write.line($0.old, $0.new) }
        lines += plan.debts.replaced.map { write.line($0.old, $0.new) }
        lines += plan.goals.replaced.map { write.line($0.old, $0.new) }
        replaced = lines.count
        records = Array(lines.prefix(RestoreSummary.longestList))
        settings = plan.settings.map { write.line($0) }
        repairs = plan.repairs
        isEmpty = plan.changesNothing
    }

    /// Turns two versions of a record into the first difference a person can see.
    private struct Writer {
        let format: NumberFormat
        let language: Language

        private func line(_ id: String, _ name: String, _ fields: [(old: String, new: String)]) -> Line {
            let shown = fields.first { $0.old != $0.new } ?? fields[0]
            let differing = fields.count(where: { $0.old != $0.new })
            return Line(id: id, name: name, now: shown.old, backup: shown.new, moreFields: max(0, differing - 1))
        }
        private func pair<Value>(_ old: Value, _ new: Value, _ text: (Value) -> String) -> (old: String, new: String) { (text(old), text(new)) }
        private func orNone(_ text: String) -> String { text.isEmpty ? String(localized: "Yok") : text }
        /// Every digit, so that two amounts that differ never look the same.
        private func money(_ amount: Decimal, _ currency: Currency = .lira) -> String {
            guard amount != 0 else { return String(localized: "Yok") }
            let short = format.twoPlaces(amount), all = format.quantity(amount)
            return (all.count > short.count ? all : short) + " " + currency.rawValue
        }

        func line(_ old: LedgerTransaction, _ new: LedgerTransaction) -> Line {
            var change = line(old.id, old.category.label, [
                pair(old.amount, new.amount) { money($0) }, pair(old.category, new.category, \.label), pair(old.day, new.day) { $0.longText(in: language) },
                pair(old.kind, new.kind, \.label), pair(old.note, new.note, orNone),
            ])
            if old.day == new.day { change.day = old.day.longText(in: language) }
            return change
        }
        func line(_ old: Asset, _ new: Asset) -> Line {
            line(old.id, old.name, [
                pair(old.quantity, new.quantity) { format.quantity($0) }, pair(old, new) { money($0.price, $0.currency) },
                pair(old, new) { money($0.averageCost, $0.currency) }, pair(old.purchaseRate, new.purchaseRate) { money($0 ?? 0) },
                pair(old, new) { money($0.dividends, $0.currency) }, pair(old.name, new.name) { $0 }, pair(old.kind, new.kind, \.label),
                pair(old.priceDay, new.priceDay) { orNone($0?.longText(in: language) ?? "") },
                pair(old, new) { orNone($0.inGoalAccount ? String(localized: "Hedef hesabına ait") : "") },
            ])
        }
        func line(_ old: Debt, _ new: Debt) -> Line {
            line(old.id, old.name, [
                pair(old.monthly, new.monthly) { money($0) }, pair(old.count, new.count) { format.quantity(Decimal($0)) },
                pair(old.firstPayment, new.firstPayment) { $0.longText(in: language) }, pair(old.name, new.name) { $0 }, pair(old.kind, new.kind, \.label),
            ])
        }
        func line(_ old: Goal, _ new: Goal) -> Line {
            line(old.id, old.name, [
                pair(old.price, new.price) { money($0) }, pair(old.saved, new.saved) { money($0) },
                pair(old.monthlySaving, new.monthlySaving) { money($0) }, pair(old.name, new.name) { $0 },
            ])
        }

        /// The opening amount of money in hand. Zero is an answer, and nothing is none.
        private func opening(_ amount: Decimal?) -> String {
            guard let amount else { return String(localized: "Yok") }
            return amount == 0 ? format.lira(0) : money(amount)
        }

        func line(_ change: RestorePlan.SettingChange) -> Line {
            switch change {
            case .dollarRate(let old, let new): line("rate", String(localized: "Dolar kuru"), [pair(old, new) { money($0) }])
            case .assetTarget(let old, let new): line("target", String(localized: "Varlık başına hedef"), [pair(old, new) { money($0) }])
            case .goalName(let old, let new): line("name", String(localized: "Hedefin adı"), [pair(old, new, orNone)])
            case .goalPrice(let old, let new): line("price", String(localized: "Birikim hedefi"), [pair(old, new) { money($0) }])
            case .goalMonthlySaving(let old, let new): line("monthly", String(localized: "Aylık birikim (TL)"), [pair(old, new) { money($0) }])
            case .goalSaved(let old, let new): line("saved", String(localized: "Elindeki katkı (TL)"), [pair(old, new) { money($0) }])
            case .openingCash(let old, let new):
                line("cash", String(localized: "Eldeki paranın başlangıcı"), [(opening(old), opening(new))])
            }
        }
    }
}

extension AppModel.RestoreProblem {
    var text: String {
        switch self {
        case .notABackup: String(localized: "Bu dosya bu uygulamanın yedeği değil. Başka bir dosya seç.")
        case .unknownVersion: String(localized: "Bu yedek uygulamanın başka bir sürümüyle alınmış. Uygulamayı güncelleyip yeniden dene.")
        case .unreadable: String(localized: "Dosya okunamadı. Dosyalar uygulamasında indirildiğinden emin ol.")
        }
    }
}
