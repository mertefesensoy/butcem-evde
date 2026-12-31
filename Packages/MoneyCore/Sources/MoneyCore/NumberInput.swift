import Foundation

/// Reads what a person typed on the keypad they really have (FR-NUM-002), and writes the text an edit
/// field starts with (FR-NUM-004).
///
/// One separator marks the decimals and the other one groups thousands. The rule:
///
/// 1. Text that uses only the keypad's own separator, once, is read with it: `12.345` on a "." keypad is
///    twelve and a bit.
/// 2. Anything else, usually pasted, is read both ways round, with groups of exactly three digits.
///    If one reading is possible, that is the number: `1.234,56`, `1.234.567`, `12.5` and `0.234` on a ","
///    keypad.
/// 3. If both are possible, `1.234` on a "," keypad, it is an error. Never a guess that could be a
///    thousand times too much.
public struct NumberInput: Hashable, Sendable {
    /// The decimal separator on the keypad.
    public let separator: Character

    public enum Problem: Error, Hashable, Sendable {
        case empty
        case notANumber
        /// It could be either of these, the smaller one first.
        case ambiguous(Decimal, Decimal)
        /// 10^18 or more.
        case tooLarge
        /// Zero, where an amount is needed.
        case zero
    }

    public init(separator: Character) { self.separator = separator }
    /// The keypad follows the phone's region, not the app's language, so this is where the separator comes from.
    public init(locale: Locale) { self.init(separator: locale.decimalSeparator?.first ?? ".") }

    public func read(_ text: String) -> Result<Decimal, Problem> {
        var cleaned = ""
        for character in text where !character.isWhitespace && character != "₺" && character != "$" {
            // Some keypads type other digits, for example Arabic ones.
            if let scalar = character.unicodeScalars.first, character.unicodeScalars.count == 1,
               scalar.properties.numericType == .decimal, let digit = character.wholeNumberValue {
                cleaned += String(digit)
            } else {
                cleaned.append(character)
            }
        }
        if cleaned.isEmpty { return .failure(.empty) }

        let others: [Character] = [".", ","].filter { $0 != separator }
        let used = others.filter { cleaned.contains($0) }
        if used.isEmpty, cleaned.count(where: { $0 == separator }) <= 1 {
            guard let plain = number(cleaned, decimal: separator, group: nil) else { return .failure(.notANumber) }
            return checked(plain)
        }
        var readings: [String] = []
        for other in used.isEmpty ? others : used {
            readings += [number(cleaned, decimal: separator, group: other), number(cleaned, decimal: other, group: separator)].compactMap { $0 }
        }
        let values = readings.map(checked)
        guard let first = values.first else { return .failure(.notANumber) }
        for other in values.dropFirst() where other != first {
            guard case .success(let a) = first, case .success(let b) = other else { return .failure(.tooLarge) }
            return .failure(.ambiguous(min(a, b), max(a, b)))
        }
        return first
    }

    /// The text for an edit field: the keypad's separator, no grouping, every digit. Zero is an empty
    /// field, as in the demo.
    public func text(for value: Decimal) -> String {
        value == 0 ? "" : value.exactText.replacingOccurrences(of: ".", with: String(separator))
    }

    private func checked(_ text: String) -> Result<Decimal, Problem> {
        guard let number = Decimal(exact: text) else { return .failure(.tooLarge) }
        return .success(number)
    }

    /// The text as plain digits with a point if it can be read with these separators, otherwise nil.
    private func number(_ text: String, decimal: Character, group: Character?) -> String? {
        let parts = text.split(separator: decimal, omittingEmptySubsequences: false)
        guard parts.count <= 2 else { return nil }
        let fraction = parts.count == 2 ? parts[1] : ""
        var whole = String(parts[0])
        if let group, whole.contains(group) {
            let groups = whole.split(separator: group, omittingEmptySubsequences: false)
            guard let first = groups.first, (1...3).contains(first.count), !first.hasPrefix("0"),
                  groups.dropFirst().allSatisfy({ $0.count == 3 }) else { return nil }
            whole = groups.joined()
        }
        guard (whole + fraction).utf8.allSatisfy({ (48...57).contains($0) }), !(whole.isEmpty && fraction.isEmpty) else { return nil }
        return (whole.isEmpty ? "0" : whole) + (fraction.isEmpty ? "" : "." + fraction)
    }
}

/// A number being typed in a form.
///
/// If the text is never touched, the value is exactly the one the form was opened with, whatever it was.
public struct NumberField: Hashable, Sendable {
    public var text: String
    public let input: NumberInput
    private let original: Decimal
    private let originalText: String

    public init(_ value: Decimal = 0, input: NumberInput) {
        self.input = input
        original = value
        originalText = input.text(for: value)
        text = originalText
    }

    public var isEmpty: Bool { text.allSatisfy(\.isWhitespace) }
    /// What the text means now, for the line that shows the understood value (FR-NUM-003).
    public var value: Result<Decimal, NumberInput.Problem> {
        text == originalText && !text.isEmpty ? .success(original) : input.read(text)
    }

    /// For a field that needs an amount: empty and zero are problems.
    public func required() throws(NumberInput.Problem) -> Decimal {
        let number = try value.get()
        if number == 0 { throw .zero }
        return number
    }
    /// For a field that may stay empty: empty is zero.
    public func optional() throws(NumberInput.Problem) -> Decimal {
        isEmpty ? 0 : try value.get()
    }
}
