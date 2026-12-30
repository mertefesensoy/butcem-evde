import Foundation

/// A JSON value whose numbers are still text.
///
/// Foundation's own readers go through `Double` or depend on the iOS version, and the oldest version we
/// support can't be tested here. This one keeps every digit (FR-NUM-001) and behaves the same everywhere.
enum JSONValue: Hashable, Sendable {
    case null
    case bool(Bool)
    case number(String)
    case string(String)
    case array([JSONValue])
    case object([String: JSONValue])

    static func number(_ value: Decimal) -> JSONValue { .number(value.exactText) }
    static func number(_ value: Int) -> JSONValue { .number(String(value)) }

    var array: [JSONValue]? { if case .array(let values) = self { values } else { nil } }
    var object: [String: JSONValue]? { if case .object(let values) = self { values } else { nil } }
}

// MARK: - Reading

struct JSONError: Error {}

extension JSONValue {
    /// Reads a whole document. Anything that isn't JSON, down to the last byte, is an error.
    init(_ data: Data) throws(JSONError) {
        guard String(data: data, encoding: .utf8) != nil else { throw JSONError() }
        var bytes = Array(data)
        if bytes.starts(with: [0xEF, 0xBB, 0xBF]) { bytes.removeFirst(3) }
        var parser = JSONParser(bytes: bytes)
        self = try parser.document()
    }
}

private struct JSONParser {
    let bytes: [UInt8]
    var position = 0
    /// Deep nesting would exhaust the stack. A backup needs four levels.
    static let maxDepth = 32

    init(bytes: [UInt8]) { self.bytes = bytes }

    mutating func document() throws(JSONError) -> JSONValue {
        let value = try value(depth: 0)
        skipSpace()
        guard position == bytes.count else { throw JSONError() }
        return value
    }

    private var next: UInt8? { position < bytes.count ? bytes[position] : nil }

    private mutating func skipSpace() {
        while let c = next, c == 0x20 || c == 0x0A || c == 0x0D || c == 0x09 { position += 1 }
    }
    private mutating func take(_ character: Unicode.Scalar) -> Bool {
        guard next == UInt8(ascii: character) else { return false }
        position += 1
        return true
    }
    private mutating func expect(_ character: Unicode.Scalar) throws(JSONError) {
        guard take(character) else { throw JSONError() }
    }

    private mutating func value(depth: Int) throws(JSONError) -> JSONValue {
        guard depth <= JSONParser.maxDepth else { throw JSONError() }
        skipSpace()
        switch next {
        case UInt8(ascii: "{"): return try object(depth: depth)
        case UInt8(ascii: "["): return try array(depth: depth)
        case UInt8(ascii: "\""): return .string(try string())
        case UInt8(ascii: "t"): return try word("true", .bool(true))
        case UInt8(ascii: "f"): return try word("false", .bool(false))
        case UInt8(ascii: "n"): return try word("null", .null)
        default: return .number(try number())
        }
    }

    private mutating func word(_ word: String, _ value: JSONValue) throws(JSONError) -> JSONValue {
        guard bytes[position...].starts(with: word.utf8) else { throw JSONError() }
        position += word.utf8.count
        return value
    }

    private mutating func object(depth: Int) throws(JSONError) -> JSONValue {
        try expect("{")
        var result: [String: JSONValue] = [:]
        skipSpace()
        if take("}") { return .object(result) }
        while true {
            skipSpace()
            let key = try string()
            skipSpace()
            try expect(":")
            result[key] = try value(depth: depth + 1) // the last of a repeated key counts, as in JavaScript
            skipSpace()
            if take(",") { continue }
            try expect("}")
            return .object(result)
        }
    }

    private mutating func array(depth: Int) throws(JSONError) -> JSONValue {
        try expect("[")
        var result: [JSONValue] = []
        skipSpace()
        if take("]") { return .array(result) }
        while true {
            result.append(try value(depth: depth + 1))
            skipSpace()
            if take(",") { continue }
            try expect("]")
            return .array(result)
        }
    }

    private mutating func digits() throws(JSONError) {
        let start = position
        while let c = next, (48...57).contains(c) { position += 1 }
        guard position > start else { throw JSONError() }
    }

    private mutating func number() throws(JSONError) -> String {
        let start = position
        _ = take("-")
        if !take("0") { try digits() }
        if take(".") { try digits() }
        if take("e") || take("E") {
            if !take("+") { _ = take("-") }
            try digits()
        }
        return String(decoding: bytes[start..<position], as: UTF8.self)
    }

    private mutating func string() throws(JSONError) -> String {
        try expect("\"")
        var units: [UInt8] = []
        while let c = next {
            position += 1
            switch c {
            case UInt8(ascii: "\""):
                return String(decoding: units, as: UTF8.self)
            case UInt8(ascii: "\\"):
                units += try escaped().utf8
            case 0..<0x20:
                throw JSONError()
            default:
                units.append(c)
            }
        }
        throw JSONError()
    }

    private mutating func escaped() throws(JSONError) -> String {
        guard let c = next else { throw JSONError() }
        position += 1
        switch c {
        case UInt8(ascii: "\""): return "\""
        case UInt8(ascii: "\\"): return "\\"
        case UInt8(ascii: "/"): return "/"
        case UInt8(ascii: "b"): return "\u{8}"
        case UInt8(ascii: "f"): return "\u{C}"
        case UInt8(ascii: "n"): return "\n"
        case UInt8(ascii: "r"): return "\r"
        case UInt8(ascii: "t"): return "\t"
        case UInt8(ascii: "u"):
            let unit = try hex()
            if let scalar = Unicode.Scalar(unit) { return String(Character(scalar)) }
            // The first half of a pair. The web version cuts names at 80 units and can leave half an emoji
            // at the end; such a half stands for nothing and is dropped.
            let after = position
            if unit < 0xDC00, take("\\"), take("u") {
                let second = try hex()
                if (0xDC00...0xDFFF).contains(second),
                   let scalar = Unicode.Scalar(0x10000 + (unit - 0xD800) << 10 + (second - 0xDC00)) {
                    return String(Character(scalar))
                }
            }
            position = after
            return ""
        default: throw JSONError()
        }
    }

    private mutating func hex() throws(JSONError) -> UInt32 {
        guard position + 4 <= bytes.count else { throw JSONError() }
        var value: UInt32 = 0
        for c in bytes[position..<position + 4] {
            switch c {
            case 48...57: value = value * 16 + UInt32(c - 48)
            case 65...70: value = value * 16 + UInt32(c - 55)
            case 97...102: value = value * 16 + UInt32(c - 87)
            default: throw JSONError()
            }
        }
        position += 4
        return value
    }
}

// MARK: - Writing

extension JSONValue {
    /// The document as a file: keys in alphabetical order, one record per line.
    var data: Data {
        var text = ""
        write(to: &text, depth: 0)
        return Data((text + "\n").utf8)
    }

    /// On one line. Equal values give equal text.
    var compactText: String {
        var text = ""
        write(to: &text, depth: 2)
        return text
    }

    private func write(to text: inout String, depth: Int) {
        // The document and its lists are spread over lines, a record inside a list is not.
        let newLine = depth < 2 ? "\n" + String(repeating: " ", count: depth + 1) : ""
        let lastLine = depth < 2 ? "\n" + String(repeating: " ", count: depth) : ""
        switch self {
        case .null: text += "null"
        case .bool(let value): text += value ? "true" : "false"
        case .number(let number): text += number
        case .string(let string): JSONValue.write(string, to: &text)
        case .array(let values):
            text += "["
            for (i, value) in values.enumerated() {
                text += (i > 0 ? "," : "") + newLine
                value.write(to: &text, depth: depth + 1)
            }
            text += (values.isEmpty ? "" : lastLine) + "]"
        case .object(let values):
            text += "{"
            for (i, item) in values.sorted(by: { $0.key < $1.key }).enumerated() {
                text += (i > 0 ? "," : "") + newLine
                JSONValue.write(item.key, to: &text)
                text += ":"
                item.value.write(to: &text, depth: depth + 1)
            }
            text += (values.isEmpty ? "" : lastLine) + "}"
        }
    }

    private static func write(_ string: String, to text: inout String) {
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
