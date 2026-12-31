import MoneyCore
import Testing
@testable import Sip

/// What VoiceOver hears when a search on Aylar has its answer. Which records fit is tested in MoneyCore.
struct RecordSearchTests {
    // covers: FR-TRX-007
    @Test func theNumberFoundIsSaid() {
        let records = Ledger.sample(today: Day(year: 2026, month: 12, day: 29)!).transactions
        #expect(RecordSearch(words: "market", records: Array(records.prefix(3))).spoken == "3 kayıt")
        #expect(RecordSearch(words: "zzz", records: []).spoken == "“zzz” ile eşleşen kayıt yok.")
    }
}

@MainActor
struct ChartAxisTests {
    /// "100b" left the reader to guess what the b is.
    // covers: FR-SUM-002
    @Test func thousandsAreWrittenOut() {
        let format = NumberFormat(language: .turkish)
        #expect(TwelveMonthsChart.axis(100_000, format) == "100 bin")
        #expect(TwelveMonthsChart.axis(2_500, format) == "2,5 bin")
        #expect(TwelveMonthsChart.axis(250, format) == "250")
        #expect(TwelveMonthsChart.axis(1_500_000, format) == "1,5 mn")
    }
}

@MainActor
struct RefusedSaveTests {
    /// The page scrolls when the count changes, so the same mistake has to count twice.
    // covers: FR-TRX-006
    @Test func theSameMistakeIsShownAgain() {
        let focus = FormFocus(), problem = FieldProblem(.amount, .number(.empty))
        focus.point(at: problem)
        #expect(focus.take(.amount))
        focus.point(at: problem)
        #expect(focus.refusals == 2 && focus.wanted == .amount)
    }
}
