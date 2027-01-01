import Foundation

/// The two languages of the app. The core uses it only for text whose grammar belongs to a rule:
/// month names, durations, and the way numbers are written.
public enum Language: String, CaseIterable, Sendable {
    case turkish = "tr", english = "en"

    /// `tr`, `tr-TR` and `tr_TR` are Turkish; everything else is English.
    public init(code: String) {
        let first = code.split { $0 == "-" || $0 == "_" }.first.map { $0.lowercased() }
        self = first == "tr" ? .turkish : .english
    }

    /// The language the running app or widget shows its texts in.
    public static var ofApp: Language { Language(code: Bundle.main.preferredLocalizations.first ?? Language.turkish.rawValue) }
}

/// A day on the calendar, without a time or a time zone (FR-CAL-001). Stored as `yyyy-MM-dd`.
public struct Day: Hashable, Comparable, Sendable, CustomStringConvertible {
    public let year: Int, month: Int, day: Int

    /// Nil when there is no such day, for example 29 February 2027.
    public init?(year: Int, month: Int, day: Int) {
        guard (1...9999).contains(year), (1...12).contains(month),
              (1...Month(year: year, month: month).dayCount).contains(day) else { return nil }
        self.init(checkedYear: year, month: month, day: day)
    }

    /// Reads `2026-12-29` and nothing else.
    public init?(_ text: String) {
        let parts = text.utf8.split(separator: UInt8(ascii: "-"), omittingEmptySubsequences: false)
        guard parts.map(\.count) == [4, 2, 2], parts.joined().allSatisfy({ (48...57).contains($0) }) else { return nil }
        let numbers = parts.map { $0.reduce(0) { $0 * 10 + Int($1 - 48) } }
        self.init(year: numbers[0], month: numbers[1], day: numbers[2])
    }

    /// The day it is at this moment in this time zone. The core never asks for the moment itself.
    public init(_ date: Date, in timeZone: TimeZone = .current) {
        let parts = Day.calendar(timeZone).dateComponents([.year, .month, .day], from: date)
        self.init(checkedYear: parts.year ?? 2000, month: parts.month ?? 1, day: parts.day ?? 1)
    }

    init(checkedYear year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    /// Noon on this day, for a date picker or a reminder.
    public func date(in timeZone: TimeZone = .current) -> Date {
        let noon = DateComponents(year: year, month: month, day: day, hour: 12)
        return Day.calendar(timeZone).date(from: noon) ?? Date(timeIntervalSinceReferenceDate: 0)
    }

    public var text: String {
        if (0...9999).contains(year) {
            // Straight from the digits, because every record of the file has a day.
            return String(unsafeUninitializedCapacity: 10) { bytes in
                func digit(_ i: Int, _ n: Int) { bytes[i] = UInt8(48 + n % 10) }
                digit(0, year / 1000); digit(1, year / 100); digit(2, year / 10); digit(3, year)
                digit(5, month / 10); digit(6, month)
                digit(8, day / 10); digit(9, day)
                bytes[4] = UInt8(ascii: "-")
                bytes[7] = UInt8(ascii: "-")
                return 10
            }
        }
        func padded(_ n: Int, _ width: Int) -> String { String(repeating: "0", count: max(0, width - String(n).count)) + String(n) }
        return "\(padded(year, 4))-\(padded(month, 2))-\(padded(day, 2))"
    }
    public var description: String { text }

    public func adding(days: Int) -> Day { Day(number: number + days) }

    /// `29 Aralık`, `29 December`.
    public func shortText(in language: Language) -> String { "\(day) \(Month.names(language)[month - 1])" }
    /// `29 Aralık 2026`, `29 December 2026`.
    public func longText(in language: Language) -> String { "\(shortText(in: language)) \(year)" }

    public static func < (a: Day, b: Day) -> Bool { (a.year, a.month, a.day) < (b.year, b.month, b.day) }

    private static func calendar(_ timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }

    // Days counted from 1 March of year 0, so that the leap day is the last day of a counted year.
    private var number: Int {
        let y = month > 2 ? year : year - 1
        let m = (month + 9) % 12
        return 365 * y + y / 4 - y / 100 + y / 400 + (153 * m + 2) / 5 + day - 1
    }
    private init(number: Int) {
        let n = max(0, number)
        let era = n / 146_097, inEra = n % 146_097
        let yearOfEra = (inEra - inEra / 1460 + inEra / 36_524 - inEra / 146_096) / 365
        let dayOfYear = inEra - (365 * yearOfEra + yearOfEra / 4 - yearOfEra / 100)
        let m = (5 * dayOfYear + 2) / 153
        let month = m < 10 ? m + 3 : m - 9
        self.init(checkedYear: era * 400 + yearOfEra + (month <= 2 ? 1 : 0), month: month, day: dayOfYear - (153 * m + 2) / 5 + 1)
    }
}

extension Day {
    /// The latest day a record may get from a person (FR-CAL-003): the same calendar day one year after `today`, and
    /// 28 February when `today` is a 29th. That day is still allowed, the next one isn't.
    ///
    /// The only place for this rule. The forms' calendars end here, and "Kaydet" asks here once more. Whatever reads a
    /// file, restores or undoes must not ask: those records exist already and keep their days.
    /// - Parameter saved: the day the record already has in the ledger, nil for a new record. The result is never
    ///   before it, so a record from before this rule can be edited without losing its day.
    public static func latest(today: Day, saved: Day?) -> Day {
        let limit = Day(checkedYear: today.year + 1, month: today.month, day: today.day)
        return max(limit, saved ?? limit)
    }
}

/// A calendar month.
public struct Month: Hashable, Comparable, Sendable, Identifiable {
    /// Years × 12 + months, so months can be counted.
    public let index: Int

    public init(year: Int, month: Int) { index = year * 12 + month - 1 }
    public init(_ day: Day) { self.init(year: day.year, month: day.month) }
    private init(index: Int) { self.index = index }

    public var id: Int { index }
    public var year: Int { index >= 0 ? index / 12 : (index - 11) / 12 }
    /// 1 to 12.
    public var number: Int { index - year * 12 + 1 }
    public var dayCount: Int {
        if number == 2 { return (year % 4 == 0 && year % 100 != 0) || year % 400 == 0 ? 29 : 28 }
        return [4, 6, 9, 11].contains(number) ? 30 : 31
    }

    public func adding(_ months: Int) -> Month { Month(index: index + months) }
    /// The 31st falls back to a short month's last day: 31 January → 28 February.
    public func day(_ n: Int) -> Day { Day(checkedYear: year, month: number, day: min(max(1, n), dayCount)) }
    public static func < (a: Month, b: Month) -> Bool { a.index < b.index }

    /// `Aralık 2026`, `December 2026`.
    public func name(in language: Language) -> String { "\(nameWithoutYear(in: language)) \(year)" }
    /// `Aralık`, `December`.
    public func nameWithoutYear(in language: Language) -> String { Month.names(language)[number - 1] }
    /// `Ara`, `Dec`.
    public func shortName(in language: Language) -> String { String(nameWithoutYear(in: language).prefix(3)) }
    /// When something happens: `2030 Temmuz'da`, `in July 2030`.
    public func whenText(in language: Language) -> String {
        switch language {
        case .turkish: "\(year) \(nameWithoutYear(in: .turkish))'\(Month.turkishEndings[number - 1])"
        case .english: "in \(name(in: .english))"
        }
    }

    static func names(_ language: Language) -> [String] {
        switch language {
        case .turkish: ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran",
                        "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"]
        case .english: ["January", "February", "March", "April", "May", "June",
                        "July", "August", "September", "October", "November", "December"]
        }
    }
    private static let turkishEndings = ["ta", "ta", "ta", "da", "ta", "da", "da", "ta", "de", "de", "da", "ta"]
}

/// A length of time in whole months.
public struct MonthSpan: Hashable, Comparable, Sendable {
    public let months: Int
    public init(months: Int) { self.months = max(0, months) }

    /// `3 yıl 7 ay`, `3 years 7 months`. Nothing left is `0 ay`, `0 months`.
    public func text(in language: Language) -> String {
        let years = months / 12, rest = months % 12
        var parts: [String] = []
        switch language {
        case .turkish:
            if years > 0 { parts.append("\(years) yıl") }
            if rest > 0 || years == 0 { parts.append("\(rest) ay") }
        case .english:
            if years > 0 { parts.append(years == 1 ? "1 year" : "\(years) years") }
            if rest > 0 || years == 0 { parts.append(rest == 1 ? "1 month" : "\(rest) months") }
        }
        return parts.joined(separator: " ")
    }
    public static func < (a: MonthSpan, b: MonthSpan) -> Bool { a.months < b.months }
}
