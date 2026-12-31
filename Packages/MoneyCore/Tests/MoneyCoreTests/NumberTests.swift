import Foundation
import Testing
@testable import MoneyCore

struct ExactNumberTests {
    // covers: FR-NUM-001
    @Test(arguments: [
        ("14.6", "14.6"), ("0.0000019", "0.0000019"), ("1e-7", "0.0000001"), ("1E+3", "1000"), ("-12.50", "-12.5"),
        ("0.30000000000000004", "0.30000000000000004"), (".5", "0.5"), ("3.", "3"), ("+7", "7"), ("-0", "0"), ("0.000", "0"),
        ("007", "7"), ("999999999999999999", "999999999999999999"), ("0e999999999999999999999", "0"), ("1e-300", "0"),
        ("12345678901234567.123456789012345678901", "12345678901234567.123456789012345678901"),
        // 39 digits: the last one is rounded away.
        ("0.123456789012345678901234567890123456785", "0.12345678901234567890123456789012345679"),
        ("0.999999999999999999999999999999999999999", "1"),
    ])
    func textToDecimalToText(text: String, expected: String) throws {
        #expect(try #require(Decimal(exact: text)).exactText == expected)
    }

    // covers: FR-NUM-001
    @Test(arguments: ["", "-", ".", "1e", "1e+", "NaN", "Infinity", "1,5", "1.2.3", "12abc", " 1", "1 ", "0x10", "١٢",
                      "1e300", "1e18", "1000000000000000000", "-1e99", "1e999999999999999999999"])
    func whatIsNotANumberOrTooLargeIsRefused(text: String) {
        #expect(Decimal(exact: text) == nil)
    }

    // covers: FR-NUM-001
    @Test func tenKurusAndTwentyKurusMakeThirty() {
        var ledger = Ledger()
        ledger.transactions = [LedgerTransaction(day: goldenDay, amount: n("0.1")), LedgerTransaction(day: goldenDay, amount: n("0.2"))]
        #expect(ledger.thisMonth(today: goldenDay).spending == n("0.3"))
        #expect([n("0.1"), n("0.2")].sum { $0 } .exactText == "0.3")
    }

    // The largest numbers the core accepts must not turn a product into "not a number".
    // covers: FR-NUM-001
    @Test func theLargestAcceptedNumbersDontOverflow() {
        let largest = n("999999999999999999"), smallest = n("1e-38")
        #expect((largest * largest * largest).isNaN == false)
        #expect((smallest * smallest * smallest).isNaN == false)
        #expect(n("1").divided(by: 0) == nil)
        #expect((largest * largest * largest).divided(by: smallest * smallest * smallest) == nil)
    }

    // covers: FR-NUM-001
    @Test func halvesAreRoundedAwayFromZero() {
        #expect(n("2.5").rounded(0) == 3)
        #expect(n("-2.5").rounded(0) == -3)
        #expect(n("0.125").rounded(2) == n("0.13"))
        #expect(n("2.4999").rounded(0) == 2)
        #expect(n("42.0001").rounded(0, .up) == 43)
        #expect(n("42").rounded(0, .up) == 42)
    }

    @Test func anAverageIsKeptShortButPrecise() {
        #expect((Decimal(8000) / 3).tidied.exactText == "2666.66666666667")
        #expect((Decimal(1) / 3).tidied.exactText == "0.333333333333333")
        #expect((n("0.0000000019") / 3).tidied.exactText == "0.000000000633333333333333")
        #expect(n("12.5").tidied == n("12.5"))
        #expect(n("123456789012345.6789").tidied == n("123456789012345.68"))
        #expect(Decimal(0).tidied == 0)
    }
}

struct NumberInputTests {
    typealias Problem = NumberInput.Problem
    static let point = NumberInput(separator: "."), comma = NumberInput(separator: ",")

    // The keypad's own separator, once, always marks the decimals.
    // covers: FR-NUM-002
    @Test func twelveAndABitIsNeverTwelveThousand() {
        #expect(Self.point.read("12.345") == .success(n("12.345")))
        #expect(Self.comma.read("12,345") == .success(n("12.345")))
        #expect(Self.point.read("1.000") == .success(1))
        #expect(Self.comma.read("1,000") == .success(1))
    }

    // covers: FR-NUM-002
    @Test(arguments: [
        ("1.234,56", "1234.56"), ("1,234.56", "1234.56"), ("1.234.567", "1234567"), ("1,234,567", "1234567"),
        ("1.234.567,8", "1234567.8"), ("12 345", "12345"), ("₺ 250", "250"), ("$7", "7"), ("250", "250"), ("0", "0"),
        ("1\u{00A0}234", "1234"), ("١٢", "12"),
    ])
    func whatHasOneReadingIsReadOnBothKeypads(text: String, expected: String) {
        #expect(Self.point.read(text) == .success(n(expected)))
        #expect(Self.comma.read(text) == .success(n(expected)))
    }

    // covers: FR-NUM-002
    @Test func theOtherSeparatorIsReadOnlyWhenItCannotMeanThousands() {
        #expect(Self.comma.read("12.5") == .success(n("12.5")))
        #expect(Self.comma.read("0.234") == .success(n("0.234")))
        #expect(Self.comma.read("1234.567") == .success(n("1234.567")))
        #expect(Self.point.read("12,5") == .success(n("12.5")))
        #expect(Self.point.read("0,000002") == .success(n("0.000002")))
        #expect(Self.comma.read("12.") == .success(12))
        #expect(Self.comma.read(",5") == .success(n("0.5")))
    }

    // covers: FR-NUM-002
    @Test func whatCouldBeAThousandTimesMoreIsAnError() {
        #expect(Self.comma.read("1.234") == .failure(.ambiguous(n("1.234"), 1234)))
        #expect(Self.point.read("1,234") == .failure(.ambiguous(n("1.234"), 1234)))
        #expect(Self.comma.read("12.000") == .failure(.ambiguous(12, 12_000)))
        #expect(Self.point.read("123,456") == .failure(.ambiguous(n("123.456"), 123_456)))
    }

    // covers: FR-NUM-002
    @Test(arguments: ["abc", "1,2,3", "1.2.3", "-5", ".", ",", "1..2", "1.23,456.7", "12.34.567", "1.2345,6", "5%", "1e5"])
    func whatHasNoReadingIsRefused(text: String) {
        #expect(Self.point.read(text) == .failure(.notANumber))
        #expect(Self.comma.read(text) == .failure(.notANumber))
    }

    @Test func emptyAndTooLargeHaveTheirOwnReasons() {
        #expect(Self.comma.read(" ") == .failure(.empty))
        #expect(Self.comma.read("₺") == .failure(.empty))
        #expect(Self.comma.read("1000000000000000000") == .failure(.tooLarge))
        #expect(Self.comma.read("999999999999999999") == .success(n("999999999999999999")))
    }

    @Test func theKeypadsSeparatorComesFromTheRegion() {
        #expect(NumberInput(locale: Locale(identifier: "tr_TR")).separator == ",")
        #expect(NumberInput(locale: Locale(identifier: "en_US")).separator == ".")
        #expect(NumberInput(separator: "٫").read("١٢٫٥") == .success(n("12.5")))
    }

    // covers: FR-NUM-004
    @Test(arguments: ["0", "12.345", "1234", "1000", "0.0000019", "2666.66666666667", "0.30000000000000004", "999999999999999999", "184"])
    func openingAndSavingChangesNothing(text: String) throws {
        for input in [Self.point, Self.comma] {
            let value = n(text)
            #expect(try NumberField(value, input: input).optional() == value)
            // Even when the same text is typed again by hand.
            if value != 0 { #expect(input.read(input.text(for: value)) == .success(value)) }
        }
    }

    // Values a form would refuse, but a backup may contain, survive too when they aren't touched.
    // covers: FR-NUM-004
    @Test func anUntouchedFieldKeepsAnyValue() throws {
        var field = NumberField(-5, input: Self.comma)
        #expect(field.text == "-5")
        #expect(try field.required() == -5)
        field.text = "-6"
        #expect(throws: Problem.notANumber) { try field.required() }
    }

    @Test func aFieldKnowsWhatItNeeds() throws {
        var field = NumberField(input: Self.point)
        #expect(field.isEmpty)
        #expect(throws: Problem.empty) { try field.required() }
        #expect(try field.optional() == 0)
        field.text = "0"
        #expect(throws: Problem.zero) { try field.required() }
        #expect(try field.optional() == 0)
        field.text = "12.345"
        #expect(try field.required() == n("12.345"))
        #expect(field.value == .success(n("12.345")))
    }
}

struct NumberFormatTests {
    // covers: FR-NUM-005
    @Test func bothLanguagesWriteTheirOwnWay() {
        #expect(turkish.twoPlaces(n("1234.56")) == "1.234,56")
        #expect(english.twoPlaces(n("1234.56")) == "1,234.56")
        #expect(turkish.percent(n("0.4392")) == "%43,9")
        #expect(english.percent(n("0.4392")) == "43.9%")
        #expect(turkish.percent(n("0.05"), signed: true) == "+%5,0")
        #expect(english.percent(n("-0.05"), signed: true) == "-5.0%")
        #expect(turkish.percent(0, signed: true) == "%0,0")
        #expect(turkish.lira(1_234_567) == "1.234.567 TL")
        #expect(english.lira(1_234_567) == "1,234,567 TL")
        #expect(turkish.price(n("7.5"), in: .dollar) == "7,50 USD")
        #expect(turkish.amount(1800, in: .lira) == "1.800 TL")
        #expect(turkish.signedAmount(-180, in: .dollar) == "-180 USD")
    }

    // covers: FR-NUM-005
    @Test func roundingAndSigns() {
        #expect(turkish.whole(n("2.5")) == "3")
        #expect(turkish.whole(n("-1234.5")) == "-1.235")
        // The web version's rounding. The demo gives 0,12 and %6,2 here.
        #expect(turkish.twoPlaces(n("0.125")) == "0,13")
        #expect(turkish.percent(n("0.0625")) == "%6,3")
        #expect(turkish.signed(n("0.4")) == "0")
        #expect(turkish.signed(n("0.5")) == "+1")
        #expect(turkish.signedLira(25_100) == "+25.100 TL")
        #expect(turkish.percent(n("-0.0001")) == "%0,0")
        #expect(turkish.whole(999) == "999")
        #expect(turkish.whole(1000) == "1.000")
        #expect(turkish.whole(0) == "0")
    }

    // covers: FR-NUM-003
    @Test func quantitiesShowTheirPlaces() {
        #expect(turkish.quantity(n("12345.678")) == "12.345,678")
        #expect(turkish.quantity(400) == "400")
        #expect(turkish.quantity(n("0.12345678901")) == "0,123456789")
        #expect(turkish.quantity(n("0.000000000012")) == "0,000000000012")
        #expect(turkish.price(n("0.5")) == "0,5")
        #expect(turkish.price(184) == "184,00")
        #expect(turkish.price(0) == "0,00")
    }

    // covers: FR-LAK-003
    @Test func aHundredPercentMeansDone() {
        #expect(turkish.progress(WaterLevel(n("9999.9"), of: 10_000)) == "%99,9")
        #expect(turkish.progress(WaterLevel(10_000, of: 10_000)) == "%100,0")
        #expect(turkish.progress(WaterLevel(12_000, of: 10_000)) == "%120,0")
        #expect(english.progress(WaterLevel(0, of: 10_000)) == "0.0%")
        // The first money saved is never shown as nothing.
        #expect(turkish.progress(WaterLevel(300, of: 900_000)) == "%0,03")
        #expect(turkish.progress(WaterLevel(450, of: 900_000)) == "%0,1")
        #expect(turkish.progress(WaterLevel(449, of: 900_000)) == "%0,05")
        #expect(turkish.progress(WaterLevel(1, of: 9_000_000)) == "%0,00001")
    }

    @Test func axisFigures() {
        #expect(turkish.compact(1_500) == "1,5b")
        #expect(english.compact(1_500) == "1.5K")
        #expect(turkish.compact(2_000_000) == "2 mn")
        #expect(english.compact(2_000_000) == "2M")
        #expect(turkish.compact(250) == "250")
    }
}
