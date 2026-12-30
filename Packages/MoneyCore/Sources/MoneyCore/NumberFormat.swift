import Foundation

/// Writes numbers the way the app's language does, whatever the phone's region (FR-NUM-005).
///
/// Written by hand on `Decimal`, so it gives the same text on every iOS version and on Linux. Values are
/// rounded half away from zero, as the web version does.
public struct NumberFormat: Hashable, Sendable {
    public let language: Language
    public init(language: Language) { self.language = language }

    /// `1.234.567` / `1,234,567`.
    public func whole(_ value: Decimal) -> String { write(value, places: 0...0) }
    /// `1.234.567 TL`.
    public func lira(_ value: Decimal) -> String { whole(value) + " TL" }
    /// Always two places: `1.234,50`.
    public func twoPlaces(_ value: Decimal) -> String { write(value, places: 2...2) }
    /// `+25.100`, `-300`, `0`.
    public func signed(_ value: Decimal) -> String { (value.rounded(0) > 0 ? "+" : "") + whole(value) }
    /// `+25.100 TL`.
    public func signedLira(_ value: Decimal) -> String { signed(value) + " TL" }

    /// As many places as the number has, up to ten: `12,345`. Also the value a form understood (FR-NUM-003).
    public func quantity(_ value: Decimal) -> String {
        // A very small number would be shown as zero: write all of it instead.
        value != 0 && value.rounded(10) == 0 ? write(value, places: 0...40) : write(value, places: 0...10)
    }
    /// Two places, or all of them for a price below 1: `184,00`, `0,0000019`.
    public func price(_ value: Decimal) -> String {
        value.magnitude < 1 && value != 0 ? quantity(value) : twoPlaces(value)
    }
    /// A price with its currency: `184,00 TL`, `7,50 USD`.
    public func price(_ value: Decimal, in currency: Currency) -> String { price(value) + " " + currency.rawValue }
    /// A whole amount with its currency: `1.800 TL`, `-180 USD`.
    public func amount(_ value: Decimal, in currency: Currency) -> String { whole(value) + " " + currency.rawValue }
    /// `+900 TL`, `-180 USD`.
    public func signedAmount(_ value: Decimal, in currency: Currency) -> String { signed(value) + " " + currency.rawValue }

    /// A share with one place: 0.4392 is `%43,9` / `43.9%`.
    public func percent(_ share: Decimal, signed: Bool = false) -> String { percent(share, signed: signed, places: 1) }

    private func percent(_ share: Decimal, signed: Bool = false, places: Int) -> String {
        let value = (share * 100).rounded(places)
        let sign = value < 0 ? "-" : signed && value > 0 ? "+" : ""
        let digits = write(value.magnitude, places: places...places)
        return language == .turkish ? sign + "%" + digits : sign + digits + "%"
    }
    /// How much of a goal or a plan is done. Never says 100 before it is done: 0.9999 is `%99,9`. Never says 0
    /// once something is there: it gets the places it needs, 300 of 900.000 is `%0,03`.
    public func progress(_ level: WaterLevel) -> String {
        let almost: Decimal = 999 / Decimal(1000)
        let share = level.isFull ? level.ratio : min(level.ratio, almost)
        if share > 0, let places = (2...6).first(where: { (share * 100).rounded($0) > 0 }), (share * 100).rounded(1) == 0 {
            return percent(share, places: places)
        }
        return percent(share)
    }

    /// A short figure for a chart's axis: `250`, `1,5b`, `2 mn` / `250`, `1.5K`, `2M`.
    public func compact(_ value: Decimal) -> String {
        let size = value.magnitude
        let (million, thousand) = language == .turkish ? (" mn", "b") : ("M", "K")
        if size >= 1_000_000 { return write(value / 1_000_000, places: 0...1) + million }
        if size >= 1000 { return write(value / 1000, places: 0...1) + thousand }
        return write(value, places: 0...1)
    }

    var decimalSeparator: Character { language == .turkish ? "," : "." }
    var groupSeparator: Character { language == .turkish ? "." : "," }

    private func write(_ value: Decimal, places: ClosedRange<Int>) -> String {
        let text = value.rounded(places.upperBound).exactText
        let parts = text.drop { $0 == "-" }.split(separator: ".")
        let digits = Array(parts.first ?? "0")
        var result = text.hasPrefix("-") ? "-" : ""
        for (i, digit) in digits.enumerated() {
            if i > 0, (digits.count - i) % 3 == 0 { result.append(groupSeparator) }
            result.append(digit)
        }
        let fraction = parts.count > 1 ? String(parts[1]) : ""
        let padded = fraction + String(repeating: "0", count: max(0, places.lowerBound - fraction.count))
        return padded.isEmpty ? result : result + String(decimalSeparator) + padded
    }
}
