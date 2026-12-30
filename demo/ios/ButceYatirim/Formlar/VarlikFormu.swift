import SwiftUI

struct VarlikFormu: View {
    @State private var x: Varlik
    @State private var adet: String
    @State private var maliyet: String
    @State private var fiyat: String
    @State private var temettu: String
    private let yeni: Bool

    init(varlik: Varlik, yeni: Bool) {
        _x = State(initialValue: varlik)
        _adet = State(initialValue: Bicim.alan(varlik.adet))
        _maliyet = State(initialValue: Bicim.alan(varlik.ortMaliyet))
        _fiyat = State(initialValue: Bicim.alan(varlik.fiyat))
        _temettu = State(initialValue: Bicim.alan(varlik.temettu))
        self.yeni = yeni
    }

    private var nakit: Bool { x.tur == .nakit }

    var body: some View {
        FormSayfasi(baslik: yeni ? "Yeni varlık" : "Varlığı düzenle", kaydet: kaydet,
                    sil: yeni ? nil : { [id = x.id] v in v.varliklar.cikar(id) }) {
            Section {
                Picker("Tür", selection: $x.tur) { ForEach(VarlikTuru.allCases) { Text($0.rawValue).tag($0) } }
                YaziAlani(ad: "Ad veya kod", metin: $x.ad)
                Picker("Para birimi", selection: $x.birim) { ForEach(ParaBirimi.allCases) { Text($0.rawValue).tag($0) } }
                SayiAlani(ad: nakit ? "Tutar" : "Adet", metin: $adet)
                if !nakit {
                    SayiAlani(ad: "Ort. birim maliyet", metin: $maliyet)
                    SayiAlani(ad: "Güncel birim fiyat", metin: $fiyat)
                    SayiAlani(ad: "Alınan temettü", metin: $temettu)
                }
            }
            Section { Toggle("Hedef hesabına ait", isOn: $x.hedefte) }
        }
    }

    private func kaydet() throws -> (inout Veri) -> Void {
        var y = x
        y.ad = try dolu(x.ad, "Ad")
        y.adet = try sayi(adet, nakit ? "Tutar" : "Adet")
        y.ortMaliyet = nakit ? 1 : try sayi(maliyet, "Ortalama maliyet", zorunlu: false)
        y.fiyat = nakit ? 1 : try sayi(fiyat, "Güncel fiyat")
        y.temettu = nakit ? 0 : try sayi(temettu, "Temettü", zorunlu: false)
        if y.fiyat != x.fiyat || y.fiyatGunu.isEmpty { y.fiyatGunu = Gun.bugun() }
        return { [y] v in v.varliklar.koy(y) }
    }
}

struct AlimFormu: View {
    let varlik: Varlik
    @State private var adet = ""
    @State private var fiyat = ""

    var body: some View {
        FormSayfasi(baslik: "\(varlik.ad): alım ekle", kaydet: {
            let y = varlik.alimEklenmis(adet: try sayi(adet, "Adet"), fiyat: try sayi(fiyat, "Alış fiyatı"))
            return { v in v.varliklar.koy(y) }
        }) {
            Section {
                SayiAlani(ad: "Alınan adet", metin: $adet)
                SayiAlani(ad: "Alış fiyatı (\(varlik.birim.ad))", metin: $fiyat)
            } footer: {
                Text("Ortalama maliyet yeniden hesaplanır. Aylık yatırım tutarına eklemek için ayrıca kayıt gir.")
            }
        }
    }
}

struct FiyatFormu: View {
    @Environment(Depo.self) private var depo
    @State private var kur = ""
    @State private var fiyatlar: [String: String] = [:]
    @State private var hazir = false

    private var liste: [Varlik] { depo.veri.varliklar.filter { $0.tur != .nakit } }

    var body: some View {
        FormSayfasi(baslik: "Fiyatları güncelle", kaydet: kaydet) {
            Section { SayiAlani(ad: "Dolar kuru (TL)", metin: $kur) }
            if !liste.isEmpty {
                Section("Birim fiyatlar") {
                    ForEach(liste) { x in
                        SayiAlani(ad: "\(x.ad) (\(x.birim.ad))", metin: Binding(get: { fiyatlar[x.id] ?? "" }, set: { fiyatlar[x.id] = $0 }))
                    }
                }
            }
        }
        .onAppear {
            guard !hazir else { return }
            hazir = true
            kur = Bicim.alan(depo.veri.ayar.dolar)
            for x in liste { fiyatlar[x.id] = Bicim.alan(x.fiyat) }
        }
    }

    private func kaydet() throws -> (inout Veri) -> Void {
        let k = try sayi(kur, "Dolar kuru", zorunlu: false)
        var degisen: [Varlik] = []
        for x in liste {
            let f = try sayi(fiyatlar[x.id] ?? "", x.ad)
            if f != x.fiyat { var y = x; y.fiyat = f; y.fiyatGunu = Gun.bugun(); degisen.append(y) }
        }
        return { [degisen] v in
            v.ayar.dolar = k
            for y in degisen { v.varliklar.koy(y) }
        }
    }
}

struct VarlikHedefiFormu: View {
    @Environment(Depo.self) private var depo
    @State private var hedef: String?

    var body: some View {
        FormSayfasi(baslik: "Varlık başına hedef", kaydet: {
            let h = try sayi(metin.wrappedValue, "Hedef", zorunlu: false)
            return { v in v.ayar.varlikHedefi = h }
        }) {
            Section {
                SayiAlani(ad: "Hedef (TL)", metin: metin)
            } footer: {
                Text("Her hisse, altın, fon ve döviz kalemi bu tutara göre ölçülür. Kapatmak için boş bırak.")
            }
        }
    }

    private var metin: Binding<String> {
        Binding(get: { hedef ?? Bicim.alan(depo.veri.ayar.varlikHedefi) }, set: { hedef = $0 })
    }
}
