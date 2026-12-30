import Foundation
import Testing
@testable import ButceYatirim

// Each test states the RIGHT behaviour inside `withKnownIssue`. It passes only while the untouched
// demo is wrong, so it proves that the defect was real. MoneyCore's own tests prove the fixes.
// One expectation per known issue: with several, one failure would hide the others.

// covers: FR-AST-002
@Test func defect1_aDollarAssetsLiraCostStaysWhatWasPaid() {
    var ledger = Veri()
    let asset = Varlik(ad: "X", tur: .hisse, birim: .usd, adet: 10, ortMaliyet: 100, fiyat: 100)
    ledger.ayar.dolar = 30 // the rate on the day of the purchase
    let paid = ledger.maliyet(asset)
    ledger.ayar.dolar = 40 // today
    #expect(paid == 30_000)
    withKnownIssue("the cost is converted at today's rate") {
        #expect(ledger.maliyet(asset) == paid)
    }
    withKnownIssue("so the exchange gain of 10,000 lira is hidden") {
        #expect(ledger.kar(asset) == 10_000)
    }
}

// covers: FR-NUM-002
@Test func defect2_aPointKeypadCanTypeTwelveAndABit() {
    withKnownIssue("three digits after a point are always read as thousands") {
        #expect(Bicim.oku("12.345") == 12.345)
    }
}

// covers: FR-NUM-001
@Test func defect3_tenKurusAndTwentyKurusMakeThirty() {
    var ledger = Veri()
    ledger.islemler = [Islem(gun: "2026-12-01", tur: .gider, kategori: "Market", tutar: 0.1),
                       Islem(gun: "2026-12-02", tur: .gider, kategori: "Market", tutar: 0.2)]
    let spent = ledger.aylar(bugun: "2026-12-29").last?.gider
    withKnownIssue("money is a binary floating point number") {
        #expect(spent == 0.3)
    }
}

// covers: FR-BAK-003
@Test @MainActor func defect4_aTranslatedLabelDoesNotTurnIncomeIntoSpending() throws {
    // The word on screen is the stored word: the screens print `rawValue`. Translating the word for an
    // English screen therefore translates the file, and the file is then read as something else.
    #expect(try demoSource("Formlar/IslemFormu.swift").contains("Text($0.rawValue)"))
    let written = try String(decoding: Depo.yedek(oneIncome()), as: UTF8.self)
    let translated = written.replacingOccurrences(of: "\"Gelir\"", with: "\"Income\"")
    #expect(translated != written)
    let read = try Depo.coz(Data(translated.utf8))
    withKnownIssue("an unknown word silently becomes spending") {
        #expect(read.islemler.first?.tur != .gider)
    }
}

// covers: FR-BAK-002
@Test func defect5_restoringAsksBeforeItReplacesSettings() {
    var mine = Veri()
    mine.ayar.dolar = 40
    mine.ayar.hedefAdi = "Araç"
    var backup = Veri()
    backup.ayar.dolar = 30
    mine.birlestir(backup)
    withKnownIssue("the settings are replaced at once, and nothing tells what will change") {
        #expect(mine.ayar.dolar == 40)
    }
}

// covers: FR-STO-002
@Test func defect6_theDataFileNamesItsProtectionClass() throws {
    // File protection exists only on a phone, so this reads the source.
    let store = try demoSource("Cekirdek/Depo.swift")
    #expect(store.contains(".write(to: dosya, options: .atomic)"))
    withKnownIssue("the file is written without a protection class") {
        #expect(store.range(of: "FileProtection|protectionKey", options: .regularExpression) != nil)
    }
}

// Not a defect, a pin: how the demo rounds a value that lies exactly between two.
@Test func pin_roundingAtAnExactHalf() {
    #expect(Bicim.tam(2.5) == "3")
    #expect(Bicim.tam(-2.5) == "-3")
    #expect(Bicim.kurus(0.125) == "0,12")
    #expect(Bicim.kurus(0.375) == "0,38")
    #expect(Bicim.yuzde(0.0625) == "%6,2")
}

private func oneIncome() -> Veri {
    var ledger = Veri()
    ledger.islemler = [Islem(id: "a", gun: "2026-12-01", tur: .gelir, kategori: "Maaş", tutar: 100)]
    return ledger
}

private func demoSource(_ path: String) throws -> String {
    let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
    return try String(contentsOf: root.appendingPathComponent("demo/ios/ButceYatirim/" + path), encoding: .utf8)
}
