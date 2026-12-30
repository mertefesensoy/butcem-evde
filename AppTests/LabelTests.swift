import Foundation
import MoneyCore
import Testing
@testable import Sip

/// Covers NFR-I18N-001 and FR-BAK-003: every stored Turkish word has an English text, and no two
/// categories of one kind read the same, because a typed label must lead to one category.
struct LabelTests {
    private func english(_ word: String) throws -> String {
        let path = try #require(Bundle.main.path(forResource: "en", ofType: "lproj"))
        return try #require(Bundle(path: path)).localizedString(forKey: word, value: "missing", table: nil)
    }

    @Test func everyStoredWordHasAnEnglishText() throws {
        let words = TransactionKind.allCases.map(\.rawValue) + BuiltInCategory.allCases.map(\.rawValue)
            + AssetKind.allCases.map(\.rawValue) + DebtKind.allCases.map(\.rawValue) + ["TL", "Dolar"]
        for word in words { #expect(try english(word) != "missing", "\(word)") }
    }

    @Test(arguments: TransactionKind.allCases)
    func labelsOfOneKindDiffer(kind: TransactionKind) throws {
        let turkish = kind.builtInCategories.map(\.rawValue)
        #expect(Set(turkish).count == turkish.count)
        #expect(Set(try turkish.map(english)).count == turkish.count)
        #expect(Set(kind.builtInCategories.map(\.label)).count == turkish.count)
    }

    @Test func aTypedLabelLeadsToItsCategory() {
        let rent = TransactionCategory(typed: " \(BuiltInCategory.rent.label) ", for: .spending, label: \.label)
        #expect(rent == TransactionCategory(.rent))
        #expect(TransactionCategory(typed: "Kedi maması", for: .spending, label: \.label).label == "Kedi maması")
    }
}
