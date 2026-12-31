import Foundation
import MoneyCore
import Testing
@testable import Sip

/// Covers NFR-I18N-001 and FR-BAK-003: every stored word has a label of its own in the catalog, and no two
/// categories of one kind read the same, because a typed label must lead to one category.
struct LabelTests {
    /// Asks the catalog itself: `label` falls back to the stored word, which would hide a missing text.
    @Test func everyStoredWordHasALabel() throws {
        let words = TransactionKind.allCases.map(\.rawValue) + BuiltInCategory.allCases.map(\.rawValue)
            + AssetKind.allCases.map(\.rawValue) + DebtKind.allCases.map(\.rawValue) + ["TL", "Dolar"]
        for word in words {
            #expect(Bundle.main.localizedString(forKey: word, value: "missing", table: nil) != "missing", "\(word)")
        }
    }

    @Test(arguments: TransactionKind.allCases)
    func labelsOfOneKindDiffer(kind: TransactionKind) {
        let stored = kind.builtInCategories.map(\.rawValue)
        #expect(Set(stored).count == stored.count)
        #expect(Set(kind.builtInCategories.map(\.label)).count == stored.count)
    }

    /// The app is in Turkish only (ADR-0122). iOS then shows Turkish whatever the phone is set to, and the
    /// numbers and dates follow the same choice.
    @Test(arguments: ["en-US", "de-DE", "tr-TR"])
    func everyPhoneGetsTurkish(phone: String) throws {
        let offered = Bundle.main.localizations.filter { $0 != "Base" }
        #expect(offered == ["tr"])
        let shown = try #require(Bundle.preferredLocalizations(from: offered, forPreferences: [phone]).first)
        #expect(Language(code: shown) == .turkish)
        #expect(Language.ofApp == .turkish)
    }

    @Test func aTypedLabelLeadsToItsCategory() {
        let rent = TransactionCategory(typed: " \(BuiltInCategory.rent.label) ", for: .spending, label: \.label)
        #expect(rent == TransactionCategory(.rent))
        #expect(TransactionCategory(typed: "Kedi maması", for: .spending, label: \.label).label == "Kedi maması")
    }
}
