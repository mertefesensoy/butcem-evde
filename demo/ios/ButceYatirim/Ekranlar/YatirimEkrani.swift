import SwiftUI

struct YatirimEkrani: View {
    @Environment(Depo.self) private var depo
    @State private var sayfa: Sayfa?

    private var v: Veri { depo.veri }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    BuyukRakam(baslik: "Portföy", deger: Bicim.tl(v.toplam(v.portfoy)),
                               aciklama: "Temettü dahil toplam getiri \(Bicim.isaretli(v.portfoyGetirisi)) TL")
                }
                OrnekUyarisi()
                KurUyarisi { sayfa = .fiyatlar }
                if v.varliklar.contains(where: { !$0.hedefte }) {
                    Section {
                        Button("Fiyatları güncelle") { sayfa = .fiyatlar }
                        Button(v.ayar.varlikHedefi > 0 ? "Varlık hedefini değiştir" : "Varlık başına hedef koy") { sayfa = .varlikHedefi }
                    }
                } else {
                    Section {
                        Text("Hisse, altın, fon, döviz, kripto ve nakit varlıklarını ekle.").foregroundStyle(.secondary)
                        Button("Varlık ekle") { sayfa = .varlik(Varlik(), yeni: true) }
                    }
                }
                ilerleme
                liste("Varlıklar", v.portfoy, hedefli: true)
                liste("Kripto", v.varliklar(.kripto), hedefli: false)
                nakit
            }
            .navigationTitle("Yatırım")
            .sayfaDuzeni($sayfa, ekleAdi: "Varlık ekle") { .varlik(Varlik(), yeni: true) }
        }
    }

    @ViewBuilder private var ilerleme: some View {
        let hedef = v.portfoyHedefi, p = v.toplam(v.portfoy)
        if hedef > 0 {
            Section {
                VStack(spacing: 8) {
                    Satir(ad: "\(Bicim.tam(p)) / \(Bicim.tl(hedef))", deger: Bicim.yuzde(p / hedef))
                    Ilerleme(oran: p / hedef, renk: Renk.yatirim)
                }
            } header: {
                Text("Hedefe ilerleme")
            } footer: {
                Text("Varlık başına " + Bicim.tl(v.ayar.varlikHedefi))
            }
        }
    }

    @ViewBuilder private func liste(_ baslik: String, _ l: [Varlik], hedefli: Bool) -> some View {
        if !l.isEmpty {
            Section(baslik) {
                ForEach(l) { x in
                    DisclosureGroup { ayrinti(x) } label: { ozet(x, hedefli: hedefli) }
                }
            }
        }
    }

    private func ozet(_ x: Varlik, hedefli: Bool) -> some View {
        let hedef = hedefli ? v.ayar.varlikHedefi : 0
        return VStack(spacing: 4) {
            Satir(ad: x.ad, deger: Bicim.tl(v.deger(x)))
            HStack {
                Text(hedef > 0 ? "Hedefin \(Bicim.yuzde(v.deger(x) / hedef)) kadarı" : x.tur.rawValue).foregroundStyle(.secondary)
                Spacer(minLength: 12)
                if let o = v.karOrani(x) { Text(Bicim.yuzde(o, isaretli: true)).foregroundStyle(Renk.isaret(o)) }
            }
            .font(.subheadline)
            if hedef > 0 { Ilerleme(oran: v.deger(x) / hedef, renk: Renk.yatirim) }
        }
    }

    @ViewBuilder private func ayrinti(_ x: Varlik) -> some View {
        Group {
            Satir(ad: "Adet", deger: Bicim.adet(x.adet))
            Satir(ad: x.fiyatGunu.isEmpty ? "Fiyat" : "Fiyat (\(Gun.kisa(x.fiyatGunu)))", deger: "\(Bicim.fiyat(x.fiyat)) \(x.birim.ad)")
            Satir(ad: "Ortalama maliyet", deger: "\(Bicim.fiyat(x.ortMaliyet)) \(x.birim.ad)")
            Satir(ad: "Toplam maliyet", deger: Bicim.tl(v.maliyet(x)))
            Satir(ad: "Kâr / zarar", deger: Bicim.isaretli(v.kar(x)) + " TL", renk: Renk.isaret(v.kar(x)))
            if x.temettu > 0 { Satir(ad: "Alınan temettü", deger: "\(Bicim.tam(x.temettu)) \(x.birim.ad)") }
        }
        .font(.subheadline)
        Button("Alım ekle") { sayfa = .alim(x) }
        Button("Düzenle") { sayfa = .varlik(x, yeni: false) }
    }

    @ViewBuilder private var nakit: some View {
        let l = v.varliklar(.nakit)
        if !l.isEmpty {
            Section("Nakit") {
                ForEach(l) { x in
                    Button { sayfa = .varlik(x, yeni: false) } label: {
                        Satir(ad: x.ad, deger: Bicim.tl(v.deger(x))).contentShape(Rectangle())
                    }
                    .foregroundStyle(Color.primary)
                }
            }
        }
    }
}
