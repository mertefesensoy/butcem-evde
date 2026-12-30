import SwiftUI

struct BorcEkrani: View {
    @Environment(Depo.self) private var depo
    @Environment(\.bugun) private var bugun
    @State private var sayfa: Sayfa?

    var body: some View {
        let l = depo.veri.borcDurumlari(bugun: bugun)
        let suren = l.filter { $0.kalanTaksit > 0 }

        NavigationStack {
            List {
                Section {
                    BuyukRakam(baslik: "Kalan borç", deger: Bicim.tl(depo.veri.kalanBorc(bugun: bugun)), aciklama: "Kalan taksitlerin toplamı")
                }
                OrnekUyarisi()
                if l.isEmpty {
                    Section {
                        Button("Borç ekle") { sayfa = .borc(Borc(), yeni: true) }
                    } footer: {
                        Text("Kart taksitlerini ve kredilerini ekle. Ödenen taksitler tarih geldikçe kendiliğinden düşer.")
                    }
                }
                kart(suren.filter { $0.borc.tur == .kart })
                liste("Krediler ve diğer borçlar", suren.filter { $0.borc.tur != .kart })
                liste("Bitenler", l.filter { $0.kalanTaksit == 0 })
            }
            .navigationTitle("Borç")
            .sayfaDuzeni($sayfa, ekleAdi: "Borç ekle") { .borc(Borc(), yeni: true) }
        }
    }

    @ViewBuilder private func kart(_ l: [BorcDurumu]) -> some View {
        let plan = depo.veri.kartPlani(bugun: bugun)
        if let ilk = plan.first {
            let enCok = max(plan.map(\.tutar).max() ?? 1, 1)
            Section("Kredi kartı taksitleri") {
                Satir(ad: "Kalan toplam", deger: Bicim.kurus(l.reduce(0) { $0 + $1.kalanTutar }) + " TL")
                Satir(ad: ilk.ay.ad + " ödemesinde", deger: Bicim.kurus(ilk.tutar) + " TL")
                ForEach(l) { satir($0) }
            }
            Section {
                ForEach(plan) { p in
                    VStack(spacing: 6) {
                        Satir(ad: p.ay.ad, deger: Bicim.kurus(p.tutar))
                        Ilerleme(oran: p.tutar / enCok, renk: Renk.gider)
                    }
                }
            } header: {
                Text("Karta düşecek taksitler")
            } footer: {
                Text("Bu taksitleri ayrıca gider olarak girme; kredi kartı ödemesinin içindedir.")
            }
        }
    }

    @ViewBuilder private func liste(_ baslik: String, _ l: [BorcDurumu]) -> some View {
        if !l.isEmpty { Section(baslik) { ForEach(l) { satir($0) } } }
    }

    private func satir(_ d: BorcDurumu) -> some View {
        DisclosureGroup {
            Satir(ad: "Ödenen taksit", deger: "\(d.odenen) / \(d.borc.taksitSayisi)").font(.subheadline)
            Satir(ad: "Son ödeme", deger: d.son.ad).font(.subheadline)
            Button("Düzenle") { sayfa = .borc(d.borc, yeni: false) }
        } label: {
            VStack(spacing: 4) {
                Satir(ad: d.borc.ad, deger: Bicim.kurus(d.kalanTutar))
                HStack {
                    Text("\(d.kalanTaksit) taksit kaldı")
                    Spacer(minLength: 12)
                    Text("ayda " + Bicim.kurus(d.borc.aylik)).monospacedDigit()
                }
                .font(.subheadline).foregroundStyle(.secondary)
                Ilerleme(oran: d.oran)
            }
        }
    }
}
