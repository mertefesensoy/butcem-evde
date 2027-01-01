import Foundation
import MoneyCore
import Testing
@testable import ButceYatirim

// The demo's own code opens our files, and we open its files. The web version's side of the same promise is
// in MoneyCore's tests, with files that the web version's code wrote.

private let today = "2026-12-29"

// covers: FR-BAK-001
@Test @MainActor func theDemoOpensOurBackup() throws {
    // With the current account as an asset, as in its own sample.
    var ours = Ledger.sample(today: Day(today)!)
    var account = AssetEdit()
    account.name = "Vadesiz hesap"
    account.kind = .cash
    account.quantity = 15_000
    ours.assets.append(Asset(account, today: Day(today)!))
    ours.settings.openingCash = nil
    let theirs = try Depo.coz(Backup.write(ours))
    #expect(theirs.netVarlik(bugun: today) == 214_400)
    #expect(theirs.kalanBorc(bugun: today) == 70_100)
    #expect(theirs.islemler.count == 128 && theirs.varliklar.count == 7 && theirs.borclar.count == 3)
    #expect(theirs.ayar.dolar == 40)
    #expect(theirs.ayar.hedefAdi == "Örnek araç", "it reads the first entry, so the main goal must come first")
    #expect(theirs.varliklar[2].fiyat == 14.6)
}

// It doesn't know money in hand, and isn't disturbed by it: net worth there is assets less debt.
// covers: FR-BAK-001, FR-CSH-001
@Test @MainActor func theDemoOpensABackupWithMoneyInHand() throws {
    let ours = Ledger.sample(today: Day(today)!), theirs = try Depo.coz(Backup.write(ours))
    #expect(ours.netWorth(today: Day(today)!).amount == 214_400)
    #expect(theirs.netVarlik(bugun: today) == 199_400)
    #expect(theirs.kalanBorc(bugun: today) == 70_100)
    #expect(theirs.islemler.count == 128 && theirs.varliklar.count == 6 && theirs.borclar.count == 3)
}

// covers: FR-BAK-001
@Test @MainActor func weOpenTheDemosBackup() throws {
    let backup = try Backup.read(Depo.yedek(Veri.ornek(bugun: today)), today: Day(today)!), ledger = backup.ledger
    #expect(backup.repairs == 0)
    #expect(backup.hasSettings)
    #expect(ledger.netWorth(today: Day(today)!).amount == 214_400)
    #expect(ledger.portfolio.totalReturn == 25_100)
    #expect(ledger.goalProgress.remaining == 504_700)
    #expect(ledger.assets[2].price == Decimal(exact: "14.6"))
}

// covers: FR-BAK-001, FR-NUM-001
@Test @MainActor func theDemosSmallAndCrookedNumbersArriveWhole() throws {
    var theirs = Veri()
    theirs.varliklar = [Varlik(ad: "X", tur: .kripto, birim: .usd, adet: 0.0000019, ortMaliyet: 1.0 / 3, fiyat: 0.1 + 0.2)]
    let asset = try #require(try Backup.read(Depo.yedek(theirs), today: Day(today)!).ledger.assets.first)
    #expect(asset.quantity == Decimal(exact: "0.0000019"))
    #expect(asset.averageCost == Decimal(exact: "0.3333333333333333"))
    #expect(asset.price == Decimal(exact: "0.30000000000000004"))
}
