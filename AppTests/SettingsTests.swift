import Foundation
import MoneyCore
import Testing
@testable import Sip

private let today = Day("2026-12-29")!

/// What the preview of a restore says.
struct RestoreSummaryTests {
    private let sample = Ledger.sample(today: today)

    private func summary(_ backup: Ledger, into ledger: Ledger) throws -> RestoreSummary {
        RestoreSummary(RestorePlan(try Backup.read(Backup.write(backup), today: today), into: ledger), language: .turkish)
    }

    // covers: FR-BAK-002
    @Test func itCountsWhatIsAddedReplacedAndKept() throws {
        let example = RestoreSummary(try #require(RestorePlan.example(today: today)), language: .turkish)
        #expect(example.added == 12 && example.replaced == 3 && !example.isEmpty)
        #expect(example.total == sample.recordCount + sample.extraGoals.count)
        let last = try #require(example.records.last)
        #expect(last.name == BuiltInCategory.transport.label && last.now == "3.250,00 TL" && last.backup == "3.650,00 TL")
        #expect(last.day == "20 Aralık 2026")
        #expect(example.settings.map(\.now) == ["40,00 TL"] && example.settings.map(\.backup) == ["41,20 TL"])
    }

    // covers: FR-BAK-002
    @Test func aBackupOfTheSameLedgerChangesNothing() throws {
        let summary = try summary(sample, into: sample)
        #expect(summary.isEmpty && summary.records.isEmpty && summary.settings.isEmpty && summary.more == 0)
        #expect(summary.unchanged == summary.total)
    }

    /// Two versions that differ must never look the same.
    @Test func aChangeShowsTheFieldThatDiffers() throws {
        var other = sample
        other.transactions[0].note = "Aralık"
        other.transactions[1].day = Day("2026-01-02")!
        other.transactions[2].amount += Decimal(exact: "0.001")!
        other.assets[0].name = "Yeni ad"
        other.debts[0].name = "Tablet"
        other.extraGoals[0].saved = 0
        let lines = try summary(other, into: sample).records
        #expect(lines.count == 6)
        #expect(lines.allSatisfy { $0.now != $0.backup })
        #expect(lines[1].backup == "2 Ocak 2026")
        #expect(lines[3].name == sample.assets[0].name && lines[3].backup == "Yeni ad")
    }

    /// One difference is shown. The others are at least counted.
    // covers: FR-BAK-002
    @Test func furtherDifferencesOfARecordAreCounted() throws {
        var other = sample
        other.transactions[0].amount += 1
        other.transactions[1].amount += 1
        other.transactions[1].note = "Aralık"
        other.transactions[1].category = TransactionCategory(.health)
        #expect(try summary(other, into: sample).records.map(\.more) == [0, 2])
    }

    @Test func theFilesNameHasNoEnding() {
        #expect(RestoreSheet.shortName("Bütçem Evde yedek 2026-12-29.json") == "Bütçem Evde yedek 2026-12-29")
        #expect(RestoreSheet.shortName("yedek.JSON") == "yedek" && RestoreSheet.shortName("yedek.txt") == "yedek.txt")
    }

    // covers: FR-BAK-002
    @Test func aLongListIsCutAndSaysHowManyMore() throws {
        var other = sample
        for i in other.transactions.indices.prefix(34) { other.transactions[i].amount += 1 }
        let summary = try summary(other, into: sample)
        #expect(summary.replaced == 34 && summary.records.count == 20 && summary.more == 14)
    }
}

struct SaveProblemTests {
    /// Somebody who deletes or restores has typed nothing, and has to hear that the records are safe instead.
    // covers: FR-STO-003
    @Test(arguments: [StorageProblem.full, .other("")]) func onlySomebodyWhoTypedIsToldThatItIsStillHere(problem: StorageProblem) {
        let typed = "azdıkların burada duruyor"
        #expect(AppModel.SaveProblem(problem: problem, attempt: .change).text.contains(typed))
        for attempt in [AppModel.SaveProblem.Attempt.deletion, .undo, .restore, .startOver] {
            #expect(!AppModel.SaveProblem(problem: problem, attempt: attempt).text.contains(typed))
        }
    }
}

struct PrivacyPolicyTests {
    // covers: FR-SHP-001
    @Test func theAppShowsThePolicyOfTheStorePack() throws {
        let repository = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let file = repository.appendingPathComponent("store/legal/privacy-policy.tr.md")
        let published = try String(contentsOf: file, encoding: .utf8).trimmingCharacters(in: .newlines)
        #expect(PrivacyPolicy.document == published, "copy the file into App/Settings/PrivacyPolicy.swift")
    }

    /// Nothing is shown that still waits for the owner.
    // covers: FR-SHP-001
    @Test func nothingUnfinishedIsShown() {
        for part in PrivacyPolicy.parts {
            switch part {
            case .title(let text), .heading(let text), .paragraph(let text), .point(let text):
                #expect(!text.contains("[") && !text.contains("Taslak") && !text.hasPrefix("#"))
            }
        }
        #expect(PrivacyPolicy.parts.first == .title("Bütçem Evde gizlilik politikası"))
        #expect(PrivacyPolicy.parts.contains(.heading("Kiminle paylaşılır")) && PrivacyPolicy.parts.contains(.heading("Silme")))
    }

    // covers: FR-SHP-001
    @Test func onlyASentenceWithAGapIsLeftOut() {
        let draft = "# Ad\n**Taslak.** Not.\nTarih: [TARİH]\n\nBir. İki. Soru: [ADRES]\n- madde"
        #expect(PrivacyPolicy.read(draft) == [.title("Ad"), .paragraph("Bir. İki."), .point("madde")])
        let filled = draft.replacingOccurrences(of: "[TARİH]", with: "1 Ocak 2027").replacingOccurrences(of: "[ADRES]", with: "a@b.example")
        #expect(PrivacyPolicy.read(filled) == [
            .title("Ad"), .paragraph("Tarih: 1 Ocak 2027"), .paragraph("Bir. İki. Soru: a@b.example"), .point("madde"),
        ])
    }
}
