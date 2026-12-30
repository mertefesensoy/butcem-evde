import SwiftUI
import Charts

struct OzetEkrani: View {
    @Environment(Depo.self) private var depo
    @Environment(\.bugun) private var bugun
    @State private var sayfa: Sayfa?

    private var v: Veri { depo.veri }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    BuyukRakam(baslik: "Net varlık", deger: Bicim.tl(v.netVarlik(bugun: bugun)),
                               aciklama: "Varlıkların toplamından kalan borç düşülür.")
                }
                OrnekUyarisi()
                if v.bos { baslangic } else { dolu }
            }
            .navigationTitle("Özet")
            .sayfaDuzeni($sayfa, ekleAdi: "Kayıt ekle") { .islem(Islem(), yeni: true) }
        }
    }

    @ViewBuilder private var baslangic: some View {
        Section {
            Button("İlk kaydı ekle") { sayfa = .islem(Islem(), yeni: true) }
            Button("Varlık ekle") { sayfa = .varlik(Varlik(), yeni: true) }
            Button("Borç ekle") { sayfa = .borc(Borc(), yeni: true) }
        } header: {
            Text("Buradan başla")
        } footer: {
            Text("Net varlığın, tasarruf oranın ve kalan borcun girdiklerinden kendiliğinden hesaplanır.")
        }
        if !depo.ornek {
            Section {
                Button("Örnek verilerle gez") { depo.ornegiAc() }
            } footer: {
                Text("Örnek veriler uydurmadır ve kaydedilmez.")
            }
        }
    }

    @ViewBuilder private var dolu: some View {
        KurUyarisi { sayfa = .fiyatlar }
        Section("Nelerden oluşuyor?") {
            ForEach(VarlikTuru.allCases) { t in
                let l = v.varliklar(t)
                if !l.isEmpty { Satir(ad: t.rawValue, deger: Bicim.tam(v.toplam(l))) }
            }
            if !v.hedefVarliklari.isEmpty {
                Satir(ad: (v.ayar.hedefAdi.isEmpty ? "Hedef" : v.ayar.hedefAdi) + " hesabı", deger: Bicim.tam(v.hedefBirikimi))
            }
            let borc = v.kalanBorc(bugun: bugun)
            Satir(ad: "Kalan borç", deger: Bicim.tam(-borc), renk: borc > 0 ? Renk.kotu : .primary)
        }
        let aylar = v.son12(bugun: bugun)
        if let simdi = aylar.last {
            Section(simdi.ay.ad) { AyKutulari(ay: simdi) }
        }
        Section("Son 12 ay (TL)") { AyGrafigi(aylar: aylar) }
        yillar
    }

    @ViewBuilder private var yillar: some View {
        let l = v.yillar(bugun: bugun)
        if !l.isEmpty {
            Section {
                if l.count > 1 { yilSatiri("", l) { String($0.yil) } }
                yilSatiri("Tasarruf oranı", l) { Bicim.yuzde($0.tasarruf) }
                yilSatiri("Aylık ort. gelir", l) { Bicim.tam($0.ortalama($0.gelir)) }
                yilSatiri("Aylık ort. gider", l) { Bicim.tam($0.ortalama($0.gider)) }
                yilSatiri("Aylık ort. yatırım", l) { Bicim.tam($0.ortalama($0.yatirim)) }
            } header: {
                Text(l.count > 1 ? "Yıllık karşılaştırma" : "\(String(l[0].yil)) yılı")
            } footer: {
                Text("Ortalamalar, kayıt girdiğin ay sayısına bölünür.")
            }
        }
    }

    private func yilSatiri(_ ad: String, _ l: [YilOzeti], _ metin: (YilOzeti) -> String) -> some View {
        Satir(ad: ad, deger: l.map(metin).joined(separator: " → "))
    }
}

struct AyGrafigi: View {
    let aylar: [AyOzeti]
    @State private var secilenAd: String?

    private struct Cubuk: Identifiable {
        let ay: String
        let tur: String
        let tutar: Double
        var id: String { ay + tur }
    }
    private var cubuklar: [Cubuk] {
        aylar.flatMap { a in
            [Cubuk(ay: a.ay.kisaAd, tur: "Gelir", tutar: a.gelir),
             Cubuk(ay: a.ay.kisaAd, tur: "Gider", tutar: a.gider),
             Cubuk(ay: a.ay.kisaAd, tur: "Yatırım", tutar: a.yatirim)]
        }
    }
    private var secilen: AyOzeti? { aylar.first { $0.ay.kisaAd == secilenAd } }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Chart(cubuklar) { c in
                BarMark(x: .value("Ay", c.ay), y: .value("Tutar", c.tutar))
                    .foregroundStyle(by: .value("Tür", c.tur))
                    .position(by: .value("Tür", c.tur))
            }
            .chartForegroundStyleScale(["Gelir": Renk.gelir, "Gider": Renk.gider, "Yatırım": Renk.yatirim])
            .chartLegend(position: .top, alignment: .leading)
            .chartYAxis {
                AxisMarks(position: .leading) { d in
                    AxisGridLine()
                    AxisValueLabel {
                        if let n = d.as(Double.self) { Text(n >= 1_000_000 ? Bicim.adet(n / 1_000_000) + " mn" : n >= 1000 ? Bicim.adet(n / 1000) + "b" : Bicim.adet(n)) }
                    }
                }
            }
            .chartXSelection(value: $secilenAd)
            .frame(height: 210)
            if let a = secilen {
                VStack(alignment: .leading, spacing: 2) {
                    Text(a.ay.ad).font(.subheadline.bold())
                    Text("Gelir \(Bicim.tam(a.gelir)) · Gider \(Bicim.tam(a.gider)) · Yatırım \(Bicim.tam(a.yatirim))")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            } else {
                Text("Bir aya dokun, tutarlarını gör.").font(.footnote).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 8)
    }
}
