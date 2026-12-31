import Foundation

extension Ledger {
    /// The records that fit every word of a search, the newest first. An empty search finds nothing (FR-TRX-007).
    ///
    /// A word fits when it is part of the category's name or of the note, begins the month's name, is the day or the
    /// year, or begins the amount. Upper case, accents and the two kinds of i make no difference.
    /// - Parameter label: a category's name on the screen. Only the app knows it.
    public func transactions(matching search: String, language: Language, label: (TransactionCategory) -> String) -> [LedgerTransaction] {
        let words = Ledger.words(in: search, language: language)
        guard !words.isEmpty else { return [] }
        let format = NumberFormat(language: language), months = Month.names(language).map(\.plainLetters)
        var labels: [TransactionCategory: String] = [:]
        let found = transactions.enumerated().filter { _, record in
            let name = labels[record.category] ?? label(record.category).plainLetters
            labels[record.category] = name
            let note = record.note.plainLetters
            var amount: String?
            return words.allSatisfy { word in
                if name.contains(word.text) || note.contains(word.text) { return true }
                guard let digits = word.digits else { return months[record.day.month - 1].hasPrefix(word.text) }
                if let number = Int(word.text), number == record.day.day || number == record.day.year { return true }
                let written = amount ?? format.price(record.amount).without(language.grouping)
                amount = written
                return written.hasPrefix(digits)
            }
        }
        // Of two on one day, the one that was written down later comes first.
        return found.sorted { ($0.element.day, $0.offset) > ($1.element.day, $1.offset) }.map(\.element)
    }

    private struct SearchWord {
        let text: String
        /// The word as the beginning of an amount, without the dots between the thousands. Nil without a digit.
        let digits: String?
    }

    private static func words(in search: String, language: Language) -> [SearchWord] {
        let all = search.plainLetters.split(whereSeparator: \.isWhitespace).map(String.init)
        // "910 TL" means 910. Alone, "lira" is a word like any other.
        let withoutUnits = all.filter { !["tl", "lira", "₺"].contains($0) }
        return (withoutUnits.isEmpty ? all : withoutUnits).map { word in
            SearchWord(text: word, digits: word.contains(where: \.isNumber) ? word.without(language.grouping) : nil)
        }
    }
}

extension Language {
    /// What stands between the thousands of a written number.
    fileprivate var grouping: Character { self == .turkish ? "." : "," }
}

extension String {
    /// Lower case, without accents and with one kind of i: "SAĞLIK" and "saglik" are the same.
    var plainLetters: String {
        var result = String.UnicodeScalarView()
        for scalar in lowercased().decomposedStringWithCanonicalMapping.unicodeScalars where !(0x300...0x36F).contains(scalar.value) {
            result.append(scalar == "ı" ? "i" : scalar)
        }
        return String(result)
    }

    fileprivate func without(_ character: Character) -> String { filter { $0 != character } }
}
