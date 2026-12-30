import SwiftUI

struct HedefEkrani: View {
    @Environment(Depo.self) private var depo
    @State private var sayfa: Sayfa?
    @State private var denenen: Double?

    private var v: Veri { depo.veri }

    var body: some View {
        NavigationStack {
            List {
                if v.ayar.hedefFiyati > 0 { dolu } else { bos }
            }
            .navigationTitle("Hedef")
            .sayfaDuzeni($sayfa, ekleAdi: "Hedefe varlık ekle") { .varlik(Varlik(hedefte: true), yeni: true) }
            .onChange(of: v.ayar) { denenen = nil }
        }
    }

    @ViewBuilder private var bos: some View {
        Section {
            BuyukRakam(baslik: "Birikim hedefi", deger: "-", aciklama: "Araç, ev, tatil ya da başka bir hedef")
        }
        OrnekUyarisi()
        Section {
            Button("Hedef belirle") { sayfa = .hedef }
        } footer: {
            Text("Hedefinin fiyatını gir. Ne kadarının tamamlandığını ve kaç ay süreceğini gör.")
        }
    }

    @ViewBuilder private var dolu: some View {
        let a = v.ayar
        Section {
            BuyukRakam(baslik: a.hedefAdi, deger: Bicim.yuzde(v.hedefOrani), aciklama: "Hedef " + Bicim.tl(a.hedefFiyati))
        }
        OrnekUyarisi()
        Section {
            ikiliCubuk
            Satir(ad: "Elindeki katkı", deger: Bicim.tam(a.hedefKatki), nokta: .accentColor)
            Satir(ad: "Hedef hesabı", deger: Bicim.tam(v.hedefBirikimi), nokta: Renk.gider)
            Satir(ad: "Kalan", deger: Bicim.tam(v.hedefKalan))
            Button("Hedefi düzenle") { sayfa = .hedef }
        }
        if v.hedefKalan > 0 { sure } else { Section { Text("Hedefe ulaştın.") } }
        hesap
    }

    private var ikiliCubuk: some View {
        GeometryReader { g in
            let f = max(v.ayar.hedefFiyati, 1)
            let ilk = min(1, v.ayar.hedefKatki / f), ikinci = min(1 - ilk, max(0, v.hedefBirikimi / f))
            HStack(spacing: 0) {
                Rectangle().fill(Color.accentColor).frame(width: g.size.width * ilk)
                Rectangle().fill(Renk.gider).frame(width: g.size.width * ikinci)
                Spacer(minLength: 0)
            }
        }
        .frame(height: 12)
        .background(Color(.systemFill))
        .clipShape(Capsule())
        .accessibilityHidden(true)
    }

    private var sure: some View {
        let onerilen = max(100, (v.hedefKalan / 36 / 100).rounded() * 100)
        let temel = v.ayar.hedefAylik > 0 ? v.ayar.hedefAylik : onerilen
        let aylik = denenen ?? temel
        let ust = max(1000, (temel * 2.5 / 1000).rounded(.up) * 1000)
        return Section {
            VStack(alignment: .leading, spacing: 10) {
                Satir(ad: "Aylık birikim", deger: Bicim.tl(aylik))
                Slider(value: Binding(get: { aylik }, set: { denenen = max(100, ($0 / 100).rounded() * 100) }),
                       in: min(100, temel)...ust) { Text("Aylık birikim") }
                    .accessibilityValue(Bicim.tl(aylik))
                Text(Veri.sure(kalan: v.hedefKalan, aylik: aylik)).font(.title.bold()).monospacedDigit()
            }
            .padding(.vertical, 6)
        } header: {
            Text("Ne kadar sürer?")
        } footer: {
            Text("Kaydırarak dene. Getiri hesaba katılmaz; hedefin fiyatıyla birikimin aynı oranda arttığı varsayılır.")
        }
    }

    @ViewBuilder private var hesap: some View {
        let l = v.hedefVarliklari
        let maliyet = l.reduce(0) { $0 + v.maliyet($1) }
        Section {
            if maliyet > 0 {
                let k = v.hedefBirikimi - maliyet
                Satir(ad: "Toplam kâr / zarar", deger: "\(Bicim.isaretli(k)) TL (\(Bicim.yuzde(k / maliyet)))", renk: Renk.isaret(k))
            }
            ForEach(l) { x in
                Button { sayfa = .varlik(x, yeni: false) } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Satir(ad: x.ad, deger: Bicim.tl(v.deger(x)))
                        Text("\(Bicim.adet(x.adet)) × \(Bicim.fiyat(x.fiyat))").font(.subheadline).foregroundStyle(.secondary)
                    }
                    .contentShape(Rectangle())
                }
                .foregroundStyle(Color.primary)
            }
        } header: {
            Text("Hedef hesabı")
        } footer: {
            if l.isEmpty { Text("Bir varlık eklerken “Hedef hesabına ait” seçeneğini açarsan burada birikir.") }
        }
    }
}
