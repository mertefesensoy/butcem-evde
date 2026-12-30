import Foundation

extension Veri {
    /// Tamamı uydurma tanıtım verisi. Dosyaya hiç yazılmaz.
    static func ornek(bugun: String = Gun.bugun()) -> Veri {
        var v = Veri()
        let simdi = Ay(gun: bugun)
        for i in 0..<16 {
            let ay = simdi.ekle(i - 15), g = 15 - i, artis = 1 + Double(i) * 0.02
            func ekle(_ gun: Int, _ t: IslemTuru, _ k: String, _ a: Int) {
                let d = ay.gun(gun)
                if d <= bugun { v.islemler.append(Islem(gun: d, tur: t, kategori: k, tutar: (Double(a) * artis).rounded())) }
            }
            ekle(1, .gelir, "Maaş", 60000); ekle(1, .gider, "Kira", 18000)
            ekle(2, .yatirim, "Hisse alımı", g % 3 == 0 ? 12000 : 8000)
            ekle(5, .gider, "Market", 9000 + g % 4 * 900); ekle(10, .gider, "Elektrik", 700)
            ekle(12, .gelir, "Ek gelir", 5000 + g % 5 * 1200)
            ekle(15, .gider, "Kredi kartı ödemesi", 11000 + g % 6 * 1500)
            ekle(20, .gider, "Ulaşım ve araç", 2500)
        }
        v.varliklar = [
            Varlik(ad: "Örnek Hisse A", tur: .hisse, adet: 400, ortMaliyet: 95, fiyat: 128, temettu: 1800, fiyatGunu: bugun),
            Varlik(ad: "Örnek Hisse B", tur: .hisse, adet: 250, ortMaliyet: 210, fiyat: 184, fiyatGunu: bugun),
            Varlik(ad: "Örnek Fon", tur: .fon, adet: 3000, ortMaliyet: 12, fiyat: 14.6, fiyatGunu: bugun),
            Varlik(ad: "Gram altın", tur: .altin, adet: 8, ortMaliyet: 4800, fiyat: 5900, fiyatGunu: bugun),
            Varlik(ad: "Örnek Coin", tur: .kripto, birim: .usd, adet: 120, ortMaliyet: 9, fiyat: 7.5, fiyatGunu: bugun),
            Varlik(ad: "Vadesiz hesap", tur: .nakit, adet: 15000, ortMaliyet: 1, fiyat: 1, fiyatGunu: bugun),
            Varlik(ad: "Örnek Hisse C", tur: .hisse, adet: 300, ortMaliyet: 140, fiyat: 151, hedefte: true, fiyatGunu: bugun),
        ]
        v.borclar = [
            Borc(ad: "Telefon taksiti", tur: .kart, taksitSayisi: 9, aylik: 2400, ilkOdeme: simdi.ekle(-3).gun(10)),
            Borc(ad: "Beyaz eşya", tur: .kart, taksitSayisi: 6, aylik: 1850, ilkOdeme: simdi.ekle(-1).gun(10)),
            Borc(ad: "İhtiyaç kredisi", tur: .kredi, taksitSayisi: 24, aylik: 3900, ilkOdeme: simdi.ekle(-10).gun(10)),
        ]
        v.ayar = Ayar(dolar: 40, varlikHedefi: 100_000, hedefAdi: "Örnek araç", hedefFiyati: 900_000,
                      hedefAylik: 12_000, hedefKatki: 350_000)
        return v
    }
}
