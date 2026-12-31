import Foundation

// Exact decimals (FR-NUM-001). A number goes from text to `Decimal` and back to text, never through
// `Double`. Note for tests: a literal such as `let x: Decimal = 14.6` does pass through `Double`;
// write `Decimal(exact: "14.6")`.

extension Decimal {
    /// Numbers with more digits than this before the decimal point are refused, so that quantity × price ×
    /// rate can never overflow.
    static let maxWholeDigits = 18

    /// Reads a plain number such as `-12.5`, `.5`, `3.` or `1e-7`, always with a point.
    ///
    /// Returns nil when the text is anything else, or is 10^18 or more. Digits after the 38th are rounded,
    /// because `Decimal` holds 38.
    public init?(exact text: some StringProtocol) { self.init(exact: text, wholeDigits: Decimal.maxWholeDigits) }

    /// With another limit, for sums and products that the core wrote itself: they may be larger than any
    /// number that is typed.
    init?(exact text: some StringProtocol, wholeDigits: Int) {
        var rest = text.utf8[...]
        var negative = false
        if let sign = rest.first, sign == UInt8(ascii: "-") || sign == UInt8(ascii: "+") {
            negative = sign == UInt8(ascii: "-")
            rest = rest.dropFirst()
        }
        var digits: [UInt8] = []
        var exponent = 0
        var sawDigit = false, sawPoint = false
        while let c = rest.first {
            if (48...57).contains(c) {
                sawDigit = true
                if c != 48 || !digits.isEmpty { digits.append(c - 48) }
                if sawPoint { exponent -= 1 }
            } else if c == UInt8(ascii: "."), !sawPoint {
                sawPoint = true
            } else {
                break
            }
            rest = rest.dropFirst()
        }
        guard sawDigit else { return nil }
        if let e = rest.first {
            guard e == UInt8(ascii: "e") || e == UInt8(ascii: "E") else { return nil }
            rest = rest.dropFirst()
            var down = false
            if let sign = rest.first, sign == UInt8(ascii: "-") || sign == UInt8(ascii: "+") {
                down = sign == UInt8(ascii: "-")
                rest = rest.dropFirst()
            }
            guard !rest.isEmpty, rest.allSatisfy({ (48...57).contains($0) }) else { return nil }
            // Beyond a few thousand it makes no difference, and a very long exponent would overflow Int.
            let size = rest.reduce(0) { min($0 * 10 + Int($1 - 48), 100_000) }
            exponent += down ? -size : size
        }
        guard digits.count + exponent <= wholeDigits || digits.isEmpty else { return nil }

        // Keep 38 significant digits and 38 places after the point; round the rest half away from zero.
        let cut = max(digits.count - 38, -38 - exponent, 0)
        if cut > 0 {
            let roundsUp = cut <= digits.count && digits[digits.count - cut] >= 5
            digits.removeLast(min(cut, digits.count))
            exponent += cut
            if roundsUp {
                var i = digits.count - 1
                while i >= 0, digits[i] == 9 { digits[i] = 0; i -= 1 }
                if i >= 0 { digits[i] += 1 } else { digits.insert(1, at: 0) }
            }
        }
        while digits.last == 0 { digits.removeLast(); exponent += 1 }
        guard !digits.isEmpty else { self = 0; return }
        // Rounding up may have reached the limit.
        guard digits.count + exponent <= wholeDigits else { return nil }

        let low = digits.suffix(19), high = digits.dropLast(19)
        func whole(_ part: ArraySlice<UInt8>) -> Decimal {
            Decimal(part.reduce(UInt64(0)) { $0 * 10 + UInt64($1) })
        }
        let significand = high.isEmpty ? whole(low) : whole(high) * pow(Decimal(10), low.count) + whole(low)
        self.init(sign: negative ? .minus : .plus, exponent: exponent, significand: significand)
    }

    /// The number as plain digits with a point: no grouping, no exponent, no trailing zeros.
    public var exactText: String {
        var text = description
        // Bytes first: this runs for every number whenever the file is saved, and hardly any ends like that.
        guard let last = text.utf8.last, last == UInt8(ascii: "0") || last == UInt8(ascii: "."), text.contains(".") else { return text }
        while text.hasSuffix("0") { text.removeLast() }
        if text.hasSuffix(".") { text.removeLast() }
        return text
    }

    /// Rounded to so many places, half away from zero, the way the demo rounds whole lira.
    func rounded(_ places: Int, _ mode: NSDecimalNumber.RoundingMode = .plain) -> Decimal {
        var source = self, result = Decimal()
        NSDecimalRound(&result, &source, places, mode)
        return result
    }

    /// The quotient, or nil when it doesn't exist or doesn't fit.
    func divided(by divisor: Decimal) -> Decimal? {
        guard divisor != 0 else { return nil }
        let result = self / divisor
        return result.isNaN ? nil : result
    }

    /// A stored average or share, rounded to 15 significant digits but never to fewer than 2 places. That
    /// keeps a repeating decimal from filling a form field, and 15 digits come back unchanged from the web
    /// version, which holds every number as a `Double`.
    var tidied: Decimal {
        guard self != 0 else { return 0 }
        let text = magnitude.exactText
        let wholeDigits = text.prefix { $0 != "." }.count
        let leadingZeros = magnitude < 1 ? text.dropFirst(2).prefix { $0 == "0" }.count : 0
        let places = magnitude < 1 ? leadingZeros + 15 : 15 - wholeDigits
        return rounded(max(2, places))
    }

    /// For drawing only: a level, an angle, a chart.
    public var drawable: Double { Double(description) ?? 0 }

    /// A whole number of this size, or nil when it isn't whole or doesn't fit.
    var wholeNumber: Int? { Int(exactText) }
}

extension Sequence {
    func sum(_ value: (Element) -> Decimal) -> Decimal { reduce(Decimal(0)) { $0 + value($1) } }
}
