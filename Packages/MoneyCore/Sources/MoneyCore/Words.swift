import Foundation

// The Turkish words here are the backup's file format, shared with the web version (FR-BAK-003).
// They are not labels: the app gives each case its own text in the person's language.

public enum TransactionKind: String, CaseIterable, Sendable, Identifiable {
    case spending = "Gider", income = "Gelir", investment = "Yatırım"
    case sale = "Yatırım satışı", transfer = "Transfer", carryOver = "Devir"
    public var id: Self { self }

    /// Kinds that count in a month's totals. The others only move money around (FR-TRX-002).
    public static let counted: [TransactionKind] = [.spending, .income, .investment]
    public static let uncounted: [TransactionKind] = [.transfer, .sale, .carryOver]

    public var builtInCategories: [BuiltInCategory] {
        switch self {
        case .income: [.salary, .extraIncome, .otherIncome]
        case .spending: [.groceries, .rent, .cardPayment, .loanInstalment, .electricity, .water, .gas,
                         .phone, .internet, .transport, .pocketMoney, .health, .education,
                         .leisure, .taxAndInsurance, .home, .cashSpending, .bankCharges, .other]
        case .investment: [.stockPurchase, .goldPurchase, .currencyPurchase, .investmentAccount, .otherInvestment]
        case .sale: [.investmentSale]
        case .transfer: [.betweenAccounts, .shortTermFund]
        case .carryOver: [.fromLastMonth]
        }
    }
}

public enum BuiltInCategory: String, CaseIterable, Sendable, Identifiable {
    case salary = "Maaş", extraIncome = "Ek gelir", otherIncome = "Diğer gelir"
    case groceries = "Market", rent = "Kira", cardPayment = "Kredi kartı ödemesi", loanInstalment = "Kredi taksiti"
    case electricity = "Elektrik", water = "Su", gas = "Doğal gaz", phone = "Telefon", internet = "İnternet ve TV"
    case transport = "Ulaşım ve araç", pocketMoney = "Harçlık", health = "Sağlık", education = "Eğitim"
    case leisure = "Tatil ve eğlence", taxAndInsurance = "Vergi ve sigorta", home = "Ev bakım ve eşya"
    case cashSpending = "Nakit harcama", bankCharges = "Banka faizi ve masrafı", other = "Diğer"
    case stockPurchase = "Hisse alımı", goldPurchase = "Altın alımı", currencyPurchase = "Döviz alımı"
    case investmentAccount = "Yatırım hesabına aktarım", otherInvestment = "Diğer yatırım"
    case investmentSale = "Yatırım satışı"
    case betweenAccounts = "Hesaplar arası transfer", shortTermFund = "Kısa vadeli fon"
    case fromLastMonth = "Önceki aydan devir"
    public var id: Self { self }
}

/// A category as the backup stores it: a built-in word, or whatever the person typed.
public struct TransactionCategory: Hashable, Sendable, Identifiable {
    /// The word in the file. Show it only when `builtIn` is nil; otherwise show the case's label.
    public let stored: String
    public var id: String { stored }
    public var builtIn: BuiltInCategory? { BuiltInCategory(rawValue: stored) }

    /// An empty word becomes "Diğer", as in the demo.
    public init(stored: String) {
        let text = stored.limited(to: TextLimit.short)
        self.stored = text.isEmpty ? BuiltInCategory.other.rawValue : text
    }
    public init(_ builtIn: BuiltInCategory) { stored = builtIn.rawValue }

    /// What a person typed. Typing the label of a built-in category picks that category, so "Rent" on an
    /// English screen and "Kira" on a Turkish one stay one category.
    public init(typed text: String, for kind: TransactionKind, label: (BuiltInCategory) -> String) {
        let typed = text.trimmed
        if let match = kind.builtInCategories.first(where: { TransactionCategory.folded(label($0)) == TransactionCategory.folded(typed) }) {
            self.init(match)
        } else {
            self.init(stored: typed)
        }
    }

    /// Lower case with one kind of i. Plain lower case turns "İ" into an i with a second dot and "I" into "i",
    /// so "İNTERNET" and "SAĞLIK" would match no Turkish label.
    private static func folded(_ text: String) -> String {
        var result = String.UnicodeScalarView()
        for scalar in text.lowercased().unicodeScalars where scalar != "\u{307}" { result.append(scalar == "ı" ? "i" : scalar) }
        return String(result)
    }

    public static let other = TransactionCategory(.other)
}

public enum AssetKind: String, CaseIterable, Sendable, Identifiable {
    case stock = "Hisse", gold = "Altın", fund = "Fon", currency = "Döviz"
    case crypto = "Kripto", cash = "Nakit", other = "Diğer"
    public var id: Self { self }
}

public enum Currency: String, CaseIterable, Sendable, Identifiable {
    case lira = "TL", dollar = "USD"
    public var id: Self { self }
}

public enum DebtKind: String, CaseIterable, Sendable, Identifiable {
    case card = "Kredi kartı", loan = "Kredi", other = "Diğer"
    public var id: Self { self }
}

/// The web version cuts names at 80 and notes at 120 UTF-16 units.
public enum TextLimit {
    public static let short = 80, note = 120
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }

    /// Cut to the web version's limit without splitting a character.
    func limited(to units: Int) -> String {
        guard utf16.count > units else { return self }
        var result = "", used = 0
        for character in self {
            used += character.utf16.count
            if used > units { break }
            result.append(character)
        }
        return result
    }
}
