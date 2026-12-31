import Foundation
import MoneyCore

// What a person reads for each stored word. The stored words are the backup's file format and never
// change (FR-BAK-003); these follow the app's language (NFR-I18N-001). Shared by the app and the widgets.

extension TransactionKind {
    var label: String {
        switch self {
        case .spending: String(localized: "Gider")
        case .income: String(localized: "Gelir")
        case .investment: String(localized: "Yatırım")
        case .sale: String(localized: "Yatırım satışı")
        case .transfer: String(localized: "Transfer")
        case .carryOver: String(localized: "Devir")
        }
    }
}

extension BuiltInCategory {
    var label: String {
        switch self {
        case .salary: String(localized: "Maaş")
        case .extraIncome: String(localized: "Ek gelir")
        case .otherIncome: String(localized: "Diğer gelir")
        case .groceries: String(localized: "Market")
        case .rent: String(localized: "Kira")
        case .cardPayment: String(localized: "Kredi kartı ödemesi")
        case .loanInstalment: String(localized: "Kredi taksiti")
        case .electricity: String(localized: "Elektrik")
        case .water: String(localized: "Su")
        case .gas: String(localized: "Doğal gaz")
        case .phone: String(localized: "Telefon")
        case .internet: String(localized: "İnternet ve TV")
        case .transport: String(localized: "Ulaşım ve araç")
        case .pocketMoney: String(localized: "Harçlık")
        case .health: String(localized: "Sağlık")
        case .education: String(localized: "Eğitim")
        case .leisure: String(localized: "Tatil ve eğlence")
        case .taxAndInsurance: String(localized: "Vergi ve sigorta")
        case .home: String(localized: "Ev bakım ve eşya")
        case .cashSpending: String(localized: "Nakit harcama")
        case .bankCharges: String(localized: "Banka faizi ve masrafı")
        case .other: String(localized: "Diğer")
        case .stockPurchase: String(localized: "Hisse alımı")
        case .goldPurchase: String(localized: "Altın alımı")
        case .currencyPurchase: String(localized: "Döviz alımı")
        case .investmentAccount: String(localized: "Yatırım hesabına aktarım")
        case .otherInvestment: String(localized: "Diğer yatırım")
        case .investmentSale: String(localized: "Yatırım satışı")
        case .betweenAccounts: String(localized: "Hesaplar arası transfer")
        case .shortTermFund: String(localized: "Kısa vadeli fon")
        case .fromLastMonth: String(localized: "Önceki aydan devir")
        }
    }
}

extension TransactionCategory {
    /// A built-in category in the app's language, or exactly what the person typed.
    var label: String { builtIn?.label ?? stored }
}

extension AssetKind {
    var label: String {
        switch self {
        case .stock: String(localized: "Hisse")
        case .gold: String(localized: "Altın")
        case .fund: String(localized: "Fon")
        case .currency: String(localized: "Döviz")
        case .crypto: String(localized: "Kripto")
        case .cash: String(localized: "Nakit")
        case .other: String(localized: "Diğer")
        }
    }
}

extension DebtKind {
    var label: String {
        switch self {
        case .card: String(localized: "Kredi kartı")
        case .loan: String(localized: "Kredi")
        case .other: String(localized: "Diğer")
        }
    }
}

extension Currency {
    /// For a picker. Amounts say "TL" and "USD" in both languages.
    var label: String {
        switch self {
        case .lira: String(localized: "TL")
        case .dollar: String(localized: "Dolar")
        }
    }
}
