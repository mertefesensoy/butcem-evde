import Foundation
import Testing
import MoneyCore

struct CalendarTests {
    // covers: FR-CAL-001
    @Test(arguments: ["2026-12-29", "2028-02-29", "2000-02-29", "0001-01-01", "9999-12-31"])
    func realDaysAreRead(text: String) { #expect(Day(text)?.text == text) }

    // covers: FR-CAL-001
    @Test(arguments: ["", "x", "2027-02-29", "1900-02-29", "2026-13-01", "2026-00-10", "2026-04-31", "2026-1-01", "2026-12-29 ",
                      "0000-01-01", "+202-01-01", "2026/12/29", "2026-12-29-1", "٢٠٢٦-١٢-٢٩"])
    func anythingElseIsNotADay(text: String) { #expect(Day(text) == nil) }

    // covers: FR-CAL-001
    @Test func theThirtyFirstFallsBackAndComesBack() {
        let first = day("2027-12-31")
        let debt = Debt(name: "D", count: 4, monthly: 1, firstPayment: first)
        #expect((0..<4).map { debt.paymentDay($0).text } == ["2027-12-31", "2028-01-31", "2028-02-29", "2028-03-31"])
    }

    // covers: FR-CAL-001
    @Test func countingDaysAgreesWithTheCalendar() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let start = day("1999-12-25"), startDate = start.date(in: calendar.timeZone)
        for step in stride(from: -800, through: 40_000, by: 37) {
            let expected = Day(calendar.date(byAdding: .day, value: step, to: startDate)!, in: calendar.timeZone)
            #expect(start.adding(days: step) == expected)
        }
    }

    // covers: FR-CAL-003
    @Test(arguments: [
        ("2026-12-29", "2027-12-29"), ("2027-01-01", "2028-01-01"), ("2026-12-31", "2027-12-31"), ("2027-04-30", "2028-04-30"),
        // A leap day has no second one a year later, and the year after 28 February 2027 ends before one.
        ("2028-02-29", "2029-02-28"), ("2027-02-28", "2028-02-28"), ("2027-03-01", "2028-03-01"),
    ])
    func aNewRecordEndsOneYearAhead(today: String, latest: String) {
        #expect(Day.latest(today: day(today), saved: nil).text == latest)
    }

    // covers: FR-CAL-003
    @Test func oneYearAgreesWithTheCalendar() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        for step in 0..<1_600 {
            let today = day("2026-12-25").adding(days: step)
            let nextYear = calendar.date(byAdding: .year, value: 1, to: today.date(in: calendar.timeZone))!
            #expect(Day.latest(today: today, saved: nil) == Day(nextYear, in: calendar.timeZone))
        }
    }

    // A record from before the rule keeps its day. It makes the year longer for itself, and never shorter.
    // covers: FR-CAL-003
    @Test func anOldRecordReachesItsOwnDay() {
        #expect(Day.latest(today: goldenDay, saved: day("2062-12-29")).text == "2062-12-29")
        #expect(Day.latest(today: goldenDay, saved: day("2027-12-30")).text == "2027-12-30")
        for near in ["2027-12-29", "2026-12-29", "1999-01-01"] {
            #expect(Day.latest(today: goldenDay, saved: day(near)).text == "2027-12-29")
        }
    }

    // The same moment is a different day in Istanbul and in New York.
    // covers: FR-CAL-002
    @Test func todayDependsOnThePlace() {
        let moment = Date(timeIntervalSince1970: 1_798_582_200) // 2026-12-29 22:10 UTC
        #expect(Day(moment, in: TimeZone(identifier: "Europe/Istanbul")!).text == "2026-12-30")
        #expect(Day(moment, in: TimeZone(identifier: "America/New_York")!).text == "2026-12-29")
    }

    // covers: FR-CAL-001, FR-CAL-002
    @Test func aDayDoesNotMoveWithTheTimeZone() {
        for name in ["Pacific/Kiritimati", "Pacific/Pago_Pago", "Europe/Istanbul"] {
            let zone = TimeZone(identifier: name)!
            #expect(Day(goldenDay.date(in: zone), in: zone) == goldenDay)
        }
    }

    @Test func monthsAcrossYearEnds() {
        let december = Month(year: 2026, month: 12)
        #expect(december.adding(1) == Month(year: 2027, month: 1))
        #expect(december.adding(-12).year == 2025)
        #expect(Month(year: 2028, month: 2).dayCount == 29)
        #expect(Month(year: 2100, month: 2).dayCount == 28)
        #expect(Month(year: 1, month: 1).adding(-15).name(in: .english) == "October -1")
    }

    @Test func namesInBothLanguages() {
        let july = Month(year: 2030, month: 7)
        #expect(july.name(in: .turkish) == "Temmuz 2030")
        #expect(july.name(in: .english) == "July 2030")
        #expect(july.shortName(in: .turkish) == "Tem")
        #expect(july.whenText(in: .turkish) == "2030 Temmuz'da")
        #expect(july.whenText(in: .english) == "in July 2030")
        #expect((1...12).map { Month(year: 2030, month: $0).whenText(in: .turkish) } == [
            "2030 Ocak'ta", "2030 Şubat'ta", "2030 Mart'ta", "2030 Nisan'da", "2030 Mayıs'ta", "2030 Haziran'da",
            "2030 Temmuz'da", "2030 Ağustos'ta", "2030 Eylül'de", "2030 Ekim'de", "2030 Kasım'da", "2030 Aralık'ta"])
        #expect(goldenDay.shortText(in: .turkish) == "29 Aralık")
        #expect(goldenDay.longText(in: .english) == "29 December 2026")
        #expect(Language(code: "tr-TR") == .turkish)
        #expect(Language(code: "trv") == .english)
        #expect(Language(code: "de") == .english)
    }

    // covers: FR-GOL-002
    @Test func durations() {
        func both(_ months: Int) -> [String] { Language.allCases.map { MonthSpan(months: months).text(in: $0) } }
        #expect(both(43) == ["3 yıl 7 ay", "3 years 7 months"])
        #expect(both(13) == ["1 yıl 1 ay", "1 year 1 month"])
        #expect(both(24) == ["2 yıl", "2 years"])
        #expect(both(5) == ["5 ay", "5 months"])
        #expect(both(0) == ["0 ay", "0 months"])
    }
}
