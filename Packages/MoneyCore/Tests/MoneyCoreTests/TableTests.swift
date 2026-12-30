import Foundation
import Testing
import MoneyCore

/// The table for a spreadsheet, read back the way a spreadsheet does.
struct TableTests {
    private func cells(_ note: String, category: TransactionCategory = .other) -> [String] {
        let table = TransactionTable([LedgerTransaction(day: goldenDay, category: category, note: note, amount: 1)])
        return Self.read(table.text)[1]
    }

    /// Splits a semicolon table with quotes into rows of cells.
    private static func read(_ text: String) -> [[String]] {
        var rows: [[String]] = [], row: [String] = [], cell = "", isQuoted = false
        var scalars = Array(text.unicodeScalars.drop { $0 == "\u{FEFF}" })[...]
        while let scalar = scalars.popFirst() {
            if isQuoted {
                if scalar != "\"" { cell.unicodeScalars.append(scalar) }
                else if scalars.first == "\"" { cell.append("\""); scalars.removeFirst() }
                else { isQuoted = false }
                continue
            }
            switch scalar {
            case "\"": isQuoted = true
            case ";": row.append(cell); cell = ""
            case "\r": break
            case "\n": row.append(cell); rows.append(row); row = []; cell = ""
            default: cell.unicodeScalars.append(scalar)
            }
        }
        return rows
    }

    // covers: FR-EXP-001
    @Test func aTurkishSpreadsheetReadsIt() {
        let table = TransactionTable([
            LedgerTransaction(day: day("2026-12-29"), kind: .spending, note: "Bakkal", amount: n("1234.5")),
            LedgerTransaction(day: day("2026-01-05"), kind: .income, note: "", amount: 84_500),
        ])
        #expect(table.count == 2)
        #expect(table.data.starts(with: [0xEF, 0xBB, 0xBF]))
        #expect(table.text == "\u{FEFF}Tarih;Tür;Kategori;Not;Tutar (TL)\r\n05.01.2026;Gelir;Diğer;;84500\r\n29.12.2026;Gider;Diğer;Bakkal;1234,5\r\n")
    }

    // covers: FR-EXP-001
    @Test func noNoteIsAFormula() {
        for note in ["=1+1", "+90 555", "-indirim", "@SUM(A1)", "  =HYPERLINK(\"x\")", "\t=1+1", "\r\n=1+1", "＝1+1"] {
            let cell = cells(note)[3]
            #expect(cell.hasPrefix("'"), "\(note)")
            #expect(cell.contains(note.filter { !$0.isWhitespace }.prefix(3)), "the text itself is still there: \(note)")
        }
        #expect(cells("Market = Pazar")[3] == "Market = Pazar", "a sign in the middle is harmless")
        #expect(cells("", category: TransactionCategory(stored: "=1+1"))[2].hasPrefix("'"), "typed categories too")
    }

    // covers: FR-EXP-001
    @Test func aNoteStaysInItsCell() {
        for note in ["elma; armut", "\"özel\" gün", "1,5 kilo", "a;\"b\";c"] { #expect(cells(note)[3] == note) }
        #expect(cells("iki\nsatır").count == 5)
        #expect(cells("iki\nsatır")[3] == "iki satır")
    }

    // covers: FR-EXP-001
    @Test func theSampleComesOutWhole() {
        let sample = Ledger.sample(today: goldenDay)
        let rows = Self.read(TransactionTable(sample.transactions).text)
        #expect(rows.count == sample.transactions.count + 1)
        #expect(rows.allSatisfy { $0.count == 5 })
        let december = rows.filter { $0[0].hasSuffix(".12.2026") && $0[1] == "Gider" }
        #expect(december.map { n($0[4].replacingOccurrences(of: ",", with: ".")) }.reduce(0, +) == 53_560, "the golden spending")
        #expect(TransactionTable([]).count == 0)
    }
}
