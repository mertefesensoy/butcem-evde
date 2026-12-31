import Foundation

/// The transactions as a table for a spreadsheet (FR-EXP-001). It only goes out: a backup is the JSON file.
///
/// Written for a spreadsheet set to Turkish: semicolons between columns, a comma in numbers, days as
/// `29.12.2026`, and a byte order mark, without which Excel shows "Gıda" as "GÄ±da".
public struct TransactionTable: Sendable {
    public let text: String
    /// How many transactions are in it.
    public let count: Int
    public var data: Data { Data(text.utf8) }

    /// Oldest first; records of one day keep their order.
    public init(_ transactions: [LedgerTransaction]) {
        let rows = transactions.enumerated()
            .sorted { ($0.element.day, $0.offset) < ($1.element.day, $1.offset) }
            .map { _, record in
                [Self.dayText(record.day), record.kind.rawValue, Self.cell(record.category.stored), Self.cell(record.note),
                 record.amount.exactText.replacingOccurrences(of: ".", with: ",")]
            }
        count = rows.count
        text = "\u{FEFF}" + ([["Tarih", "Tür", "Kategori", "Not", "Tutar (TL)"]] + rows)
            .map { $0.joined(separator: ";") + "\r\n" }.joined()
    }

    private static func dayText(_ day: Day) -> String {
        func two(_ n: Int) -> String { n < 10 ? "0\(n)" : "\(n)" }
        return "\(two(day.day)).\(two(day.month)).\(day.year)"
    }

    /// A typed text as one cell. A spreadsheet runs a text that begins with one of these signs as a formula,
    /// also behind spaces, and a backup from somebody else could carry one: the apostrophe makes it text.
    private static func cell(_ typed: String) -> String {
        let line = String(String.UnicodeScalarView(typed.unicodeScalars.map { breaks.contains($0) ? " " : $0 }))
        let first = line.unicodeScalars.first { !CharacterSet.whitespaces.contains($0) }
        let safe = first.map(formulaSigns.contains) == true ? "'" + line : line
        return safe.contains(";") || safe.contains("\"") || safe.contains(",")
            ? "\"" + safe.replacingOccurrences(of: "\"", with: "\"\"") + "\"" : safe
    }

    private static let breaks = CharacterSet.controlCharacters.union(.newlines)
    /// Also their full-width forms, which spreadsheets in some languages read the same way.
    private static let formulaSigns = Set("=+-@＝＋－＠".unicodeScalars)
}
