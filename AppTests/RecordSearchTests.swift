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
