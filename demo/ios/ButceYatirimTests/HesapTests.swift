import XCTest
@testable import ButceYatirim

final class HesapTests: XCTestCase {
    func testSayiOkuma() {
        XCTAssertEqual(Bicim.oku("1.234,56"), 1234.56)
        XCTAssertEqual(Bicim.oku("1.500"), 1500)
        XCTAssertEqual(Bicim.oku("12.5"), 12.5)
        XCTAssertEqual(Bicim.oku("0.234"), 0.234)
        XCTAssertEqual(Bicim.oku("0,000002"), 0.000002)
        for s in ["", "abc", "1,2,3", "-5", "."] { XCTAssertNil(Bicim.oku(s), s) }
    }
    func testBicim() {
        XCTAssertEqual(Bicim.tl(1234567.4), "1.234.567 TL")
        XCTAssertEqual(Bicim.yuzde(-0.124), "-%12,4")
        XCTAssertEqual(Bicim.isaretli(-0.2), "0")
        XCTAssertEqual(Bicim.fiyat(0.0000019), "0,0000019")
        for n in [1234.56, 0.000002, 1_000_000] { XCTAssertEqual(Bicim.oku(Bicim.alan(n)), n) }
    }
    func testTakvim() {
        XCTAssertEqual(Ay(gun: "2026-12-05").ekle(1).ad, "Ocak 2027")
        XCTAssertEqual(Ay(gun: "2027-01-31").ekle(1).gun(31), "2027-02-28")
        XCTAssertFalse(Gun.gecerli("2027-02-29"))
        XCTAssertEqual(Gun.metin(Gun.tarih("2028-02-29")), "2028-02-29")
    }
    func testTaksitler() {
        let b = Borc(ad: "T", taksitSayisi: 6, aylik: 1000, ilkOdeme: "2026-10-31")
        XCTAssertEqual(b.durum(bugun: "2026-10-30").odenen, 0)
        XCTAssertEqual(b.durum(bugun: "2026-11-30").odenen, 2)
        let d = b.durum(bugun: "2026-12-31")
        XCTAssertEqual(d.kalanTutar, 3000); XCTAssertEqual(d.sonraki.ad, "Ocak 2027"); XCTAssertEqual(d.son.ad, "Mart 2027")
        XCTAssertEqual(b.durum(bugun: "2030-01-01").kalanTaksit, 0)
    }
    func testOzet() {
        var v = Veri()
        v.islemler = [Islem(gun: "2026-10-01", tur: .gelir, kategori: "Maaş", tutar: 100),
                      Islem(gun: "2026-12-01", tur: .gelir, kategori: "Maaş", tutar: 200),
                      Islem(gun: "2026-12-02", tur: .gider, kategori: "Kira", tutar: 50),
                      Islem(gun: "2026-12-03", tur: .satis, kategori: "S", tutar: 999)]
        let a = v.aylar(bugun: "2026-12-29")
        XCTAssertEqual(a.map(\.kayitVar), [true, false, true])
        XCTAssertEqual(a.last?.tasarruf, 0.75)
        XCTAssertEqual(v.son12(bugun: "2026-12-29").count, 12)
        XCTAssertEqual(v.yillar(bugun: "2026-12-29").first?.aySayisi, 2)
        XCTAssertEqual(Veri.sure(kalan: 60000, aylik: 5000), "1 yıl")
        XCTAssertEqual(Veri.sure(kalan: 1, aylik: 0), "-")
    }
    /// Beklenen değerler web uygulamasının aynı örnek verilerle gösterdiği sonuçlardır.
    func testWebIleAyniSonuc() {
        let g = "2026-12-29", v = Veri.ornek(bugun: g)
        XCTAssertEqual(v.netVarlik(bugun: g), 214_400, accuracy: 0.5)
        XCTAssertEqual(v.toplam(v.portfoy), 188_200, accuracy: 0.5)
        XCTAssertEqual(v.portfoyGetirisi, 25_100, accuracy: 0.5)
        XCTAssertEqual(v.kalanBorc(bugun: g), 70_100, accuracy: 0.5)
        XCTAssertEqual(v.hedefKalan, 504_700, accuracy: 0.5)
        XCTAssertEqual(Veri.sure(kalan: v.hedefKalan, aylik: 12_000), "3 yıl 7 ay")
        XCTAssertEqual(v.aylar(bugun: g).last?.gelir, 84_500); XCTAssertEqual(v.aylar(bugun: g).last?.gider, 53_560)
        XCTAssertEqual(v.kartPlani(bugun: g).map(\.tutar), [4250, 4250, 4250, 4250, 2400])
    }
    func testKategoriOnerileri() {
        XCTAssertEqual(Array(Veri().kategoriOnerileri(.gider).prefix(3)), ["Market", "Kira", "Diğer"])
        var v = Veri()
        v.islemler = [Islem(tur: .gider, kategori: "Diğer", tutar: 1), Islem(tur: .gider, kategori: "Kira", tutar: 1)]
        let l = v.kategoriOnerileri(.gider)
        XCTAssertEqual(l.first, "Kira"); XCTAssertEqual(l.filter { $0 == "Diğer" }.count, 1)
        XCTAssertFalse(v.kategoriOnerileri(.gelir).contains("Kira"))
    }
    func testAlim() {
        let v = Varlik(adet: 100, ortMaliyet: 10.5).alimEklenmis(adet: 100, fiyat: 14.5)
        XCTAssertEqual(v.ortMaliyet, 12.5); XCTAssertEqual(v.adet, 200)
    }
    @MainActor func testDepo() async throws {
        let u = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + "/b.json")
        let d = Depo(dosya: u)
        XCTAssertTrue(d.degistir { $0.islemler.koy(Islem(id: "1", kategori: "K", tutar: 5)); $0.ayar.dolar = 40 })
        XCTAssertEqual(Depo(dosya: u).veri, d.veri)
        d.ornegiAc(); d.degistir { $0.islemler = [] }; d.ornegiKapat()
        XCTAssertEqual(d.veri.islemler.count, 1); XCTAssertEqual(Depo(dosya: u).veri, d.veri)
        try Data("bozuk".utf8).write(to: u)
        let k = Depo(dosya: u)
        XCTAssertNotNil(k.hata); XCTAssertFalse(k.degistir { $0.islemler = [] })
        XCTAssertEqual(try String(contentsOf: u, encoding: .utf8), "bozuk")
    }
    @MainActor func testWebYedegi() async throws {
        let j = #"{"surum":1,"tx":[{"id":"a","d":"2026-12-01","tur":"Gelir","kat":"Maaş","not":"","a":10},{"id":"b","d":"x","tur":"?","a":null}],"as":[{"id":"c","k":"X","s":"Kripto","cur":"USD","q":2,"o":1,"f":3,"t":0,"h":false,"pd":""}],"de":[{"id":"d","k":"T","o":"Kredi kartı","n":1e9,"a":5,"d":"2026-12-01"}],"ay":[{"id":"genel","usd":40,"vh":0,"hk":"","hf":0,"hm":0,"ha":0}]}"#
        let v = try Depo.coz(Data(j.utf8))
        XCTAssertEqual(v.islemler[0].tutar, 10); XCTAssertEqual(v.islemler[1].kategori, "Diğer")
        XCTAssertEqual(v.toplam(v.varliklar), 240); XCTAssertEqual(v.borclar[0].taksitSayisi, 600)
        XCTAssertThrowsError(try Depo.coz(Data("{}".utf8)))
        XCTAssertEqual(try Depo.coz(Depo.yedek(v)), v)
    }
    @MainActor func testWebYedekDosyasi() async throws {
        // Yalnızca geliştirme sırasında gerçek bir web yedeğiyle denemek için.
        guard let p = ProcessInfo.processInfo.environment["WEB_YEDEK"] else { throw XCTSkip("WEB_YEDEK verilmedi") }
        let v = try Depo.coz(Data(contentsOf: URL(fileURLWithPath: p)))
        XCTAssertFalse(v.bos); print("web yedeği net varlık:", Bicim.tl(v.netVarlik()))
    }
}
