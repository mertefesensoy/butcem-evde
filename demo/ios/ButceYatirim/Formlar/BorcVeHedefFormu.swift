import SwiftUI

struct BorcFormu: View {
    @State private var x: Borc
    @State private var aylik: String
    @State private var sayisi: String
    private let yeni: Bool

    init(borc: Borc, yeni: Bool) {
        _x = State(initialValue: borc)
        _aylik = State(initialValue: Bicim.alan(borc.aylik))
        _sayisi = State(initialValue: yeni ? "" : String(borc.taksitSayisi))
        self.yeni = yeni
    }

    var body: some View {
        FormSayfasi(baslik: yeni ? "Yeni borç" : "Borcu düzenle", kaydet: kaydet,
                    sil: yeni ? nil : { [id = x.id] v in v.borclar.cikar(id) }) {
            Section {
                Picker("Tür", selection: $x.tur) { ForEach(BorcTuru.allCases) { Text($0.rawValue).tag($0) } }
                YaziAlani(ad: "Ad", metin: $x.ad)
                SayiAlani(ad: "Aylık taksit (TL)", metin: $aylik)
                SayiAlani(ad: "Toplam taksit sayısı", metin: $sayisi)
                GunAlani(ad: "İlk ödeme tarihi", gun: $x.ilkOdeme)
            } footer: {
                Text("Geçmiş tarihli taksitler ödenmiş sayılır.")
            }
        }
    }

    private func kaydet() throws -> (inout Veri) -> Void {
        var y = x
        y.ad = try dolu(x.ad, "Ad")
        y.aylik = try sayi(aylik, "Aylık taksit")
        let n = try sayi(sayisi, "Taksit sayısı")
        guard n >= 1, n <= 600, n.rounded() == n else { throw DepoHatasi("Taksit sayısı 1 ile 600 arasında tam sayı olmalı.") }
        y.taksitSayisi = Int(n)
        return { [y] v in v.borclar.koy(y) }
    }
}

struct HedefFormu: View {
    @Environment(Depo.self) private var depo
    @State private var ad = ""
    @State private var fiyat = ""
    @State private var katki = ""
    @State private var aylik = ""
    @State private var hazir = false

    var body: some View {
        FormSayfasi(baslik: "Birikim hedefi", kaydet: kaydet) {
            Section {
                YaziAlani(ad: "Hedefin adı", metin: $ad)
                SayiAlani(ad: "Fiyatı (TL)", metin: $fiyat)
                SayiAlani(ad: "Elindeki katkı (TL)", metin: $katki)
                SayiAlani(ad: "Aylık birikim (TL)", metin: $aylik)
            } footer: {
                Text("Katkı, örneğin satacağın aracın değeridir ve net varlığına eklenmez. Katkı ve aylık birikim isteğe bağlıdır.")
            }
        }
        .onAppear {
            guard !hazir else { return }
            hazir = true
            let a = depo.veri.ayar
            ad = a.hedefAdi; fiyat = Bicim.alan(a.hedefFiyati); katki = Bicim.alan(a.hedefKatki); aylik = Bicim.alan(a.hedefAylik)
        }
    }

    private func kaydet() throws -> (inout Veri) -> Void {
        let ad = try dolu(ad, "Hedefin adı"), f = try sayi(fiyat, "Hedefin fiyatı")
        let k = try sayi(katki, "Katkı", zorunlu: false), a = try sayi(aylik, "Aylık birikim", zorunlu: false)
        return { v in
            v.ayar.hedefAdi = ad
            v.ayar.hedefFiyati = f
            v.ayar.hedefKatki = k
            v.ayar.hedefAylik = a
        }
    }
}
