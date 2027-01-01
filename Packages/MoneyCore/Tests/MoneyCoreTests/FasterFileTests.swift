import Foundation
import Testing
@testable import MoneyCore

// The file is written and read faster since 31 December 2026 (docs/implementations/2026-12-31-speed.md). The format is
// shared with the web version, so the bytes have to be the same as before.

@Suite("The faster file is the same file (FR-BAK-001)")
struct FasterFileTests {
    static let texts = ["", "Market", "Kahve & \"çay\"", "a\\b", "satır\nsonu\r\t", "\0\u{1}\u{F}\u{10}\u{1F}\u{20}\u{7F}", "😀 ş ğ İ ı", "e\u{301}", "\u{2028}"]

    @Test func madeUpLedgersGiveTheSameBytes() {
        var dice = Dice(31)
        for _ in 0..<300 {
            let ledger = Ledger.random(&dice, today: goldenDay)
            guard let json = try? JSONValue(Backup.write(ledger)) else { Issue.record("not JSON"); return }
            #expect(json.data == json.formerData)
            #expect(json.data == Backup.write(ledger))
            #expect(json.compactText == json.formerCompactText)
        }
    }

    /// Transactions are written without the dictionary that the other records go through.
    @Test func aRecordOfEveryTextGivesTheSameBytes() {
        for text in FasterFileTests.texts {
            for amount in ["0", "12.5", "-0.05", "100", "999999999999999999.99"] {
                var ledger = Ledger()
                ledger.transactions = [LedgerTransaction(id: "x" + text, day: goldenDay, kind: .sale, category: TransactionCategory(stored: "k" + text),
                                                         note: text, amount: n(amount))]
                let former = JSONValue.object([
                    "id": .string("x" + text), "d": .string("2026-12-29"), "tur": .string(TransactionKind.sale.rawValue),
                    "kat": .string("k" + text), "not": .string(text), "a": .number(amount),
                ])
                let file = JSONValue.object(["surum": .number(Backup.version), "tx": .array([former]), "as": .array([]), "de": .array([]), "ay": .array([]), "ep": .number("0")])
                #expect(Backup.write(ledger) == file.formerData)
            }
        }
    }

    @Test func everyShapeGivesTheSameBytes() {
        let leaves = FasterFileTests.texts.map(JSONValue.string) + [.null, .bool(true), .bool(false), .number("-3"), .array([]), .object([:])]
        let record = JSONValue.object(Dictionary(uniqueKeysWithValues: zip(FasterFileTests.texts, leaves)))
        for value in leaves + [.array(leaves), record, .array([record, .array([record])]), .object(["b": .array([record, record]), "a": record])] {
            #expect(value.data == value.formerData)
            #expect(value.compactText == value.formerCompactText)
        }
    }

    @Test func everyTextComesBack() throws {
        for text in FasterFileTests.texts + ["\"", "\\", "a\"", "\"a", "ab\\"] {
            #expect(try JSONValue(JSONValue.string(text).data) == .string(text))
        }
        #expect(throws: JSONError.self) { try JSONValue(Data("\"a".utf8)) }
        #expect(throws: JSONError.self) { try JSONValue(Data("\"a\nb\"".utf8)) }
        #expect(throws: JSONError.self) { try JSONValue(Data("\"a\\".utf8)) }
    }

    /// A year with five digits can't be typed, but the last of 600 instalments can reach one.
    @Test(arguments: [(1, 1, 1, "0001-01-01"), (999, 12, 31, "0999-12-31"), (2026, 12, 9, "2026-12-09"), (9999, 10, 10, "9999-10-10"), (10_049, 2, 3, "10049-02-03")])
    func daysAreWrittenAsBefore(year: Int, month: Int, day: Int, text: String) {
        #expect(Day(checkedYear: year, month: month, day: day).text == text)
    }
}

/// The writer as it was until 31 December 2026, slow and simple.
private extension JSONValue {
    var formerData: Data {
        var text = ""
        formerWrite(to: &text, depth: 0)
        return Data((text + "\n").utf8)
    }

    var formerCompactText: String {
        var text = ""
        formerWrite(to: &text, depth: 2)
        return text
    }

    private func formerWrite(to text: inout String, depth: Int) {
        // The document and its lists are spread over lines, a record inside a list is not.
        let newLine = depth < 2 ? "\n" + String(repeating: " ", count: depth + 1) : ""
        let lastLine = depth < 2 ? "\n" + String(repeating: " ", count: depth) : ""
        switch self {
        case .null: text += "null"
        case .bool(let value): text += value ? "true" : "false"
        case .number(let number): text += number
        case .string(let string): JSONValue.formerWrite(string, to: &text)
        case .written(let record): text += String(decoding: record, as: UTF8.self)
        case .array(let values):
            text += "["
            for (i, value) in values.enumerated() {
                text += (i > 0 ? "," : "") + newLine
                value.formerWrite(to: &text, depth: depth + 1)
            }
            text += (values.isEmpty ? "" : lastLine) + "]"
        case .object(let values):
            text += "{"
            for (i, item) in values.sorted(by: { $0.key < $1.key }).enumerated() {
                text += (i > 0 ? "," : "") + newLine
                JSONValue.formerWrite(item.key, to: &text)
                text += ":"
                item.value.formerWrite(to: &text, depth: depth + 1)
            }
            text += (values.isEmpty ? "" : lastLine) + "}"
        }
    }

    private static func formerWrite(_ string: String, to text: inout String) {
        text += "\""
        for scalar in string.unicodeScalars {
            switch scalar {
            case "\"": text += "\\\""
            case "\\": text += "\\\\"
            case "\n": text += "\\n"
            case "\r": text += "\\r"
            case "\t": text += "\\t"
            case "\0"..<" ":
                let hex = String(scalar.value, radix: 16)
                text += "\\u" + String(repeating: "0", count: 4 - hex.count) + hex
            default: text.unicodeScalars.append(scalar)
            }
        }
        text += "\""
    }
}
