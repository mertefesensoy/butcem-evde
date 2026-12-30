import SwiftUI

struct AylarEkrani: View {
    @Environment(Depo.self) private var depo
    @Environment(\.bugun) private var bugun
    @State private var sayfa: Sayfa?
    @State private var secilen: Ay?

    var body: some View {
        let aylar = depo.veri.aylar(bugun: bugun)
        let simdi = Ay(gun: bugun)
        let a = aylar.first { $0.ay == secilen } ?? aylar.first { $0.ay == simdi } ?? AyOzeti(ay: simdi)

        NavigationStack {
            List {
                Section {
                    BuyukRakam(baslik: "Ay sonucu", deger: Bicim.isaretli(a.kalan) + " TL", aciklama: "Gelirden gider çıkınca kalan")
                }
                OrnekUyarisi()
                Section {
                    HStack {
                        ok("chevron.left", "Önceki ay", a.ay.ekle(-1), aylar)
                        Spacer()
                        Text(a.ay.ad).font(.headline)
                        Spacer()
                        ok("chevron.right", "Sonraki ay", a.ay.ekle(1), aylar)
                    }
                    AyKutulari(ay: a)
                }
                if !a.kayitVar {
                    Section {
                        Text("Bu ayda kayıt yok.").foregroundStyle(.secondary)
                        Button("Kayıt ekle") { sayfa = yeniKayit(a.ay) }
                    }
                }
                bolum("Giderler", a.ay, [.gider], Renk.gider)
                bolum("Gelirler", a.ay, [.gelir], Renk.gelir)
                bolum("Yatırımlar", a.ay, [.yatirim], Renk.yatirim)
                bolum("Diğer hareketler", a.ay, [.satis, .transfer, .devir], nil)
            }
            .navigationTitle("Aylar")
            .sayfaDuzeni($sayfa, ekleAdi: "Kayıt ekle") { yeniKayit(a.ay) }
        }
    }

    private func yeniKayit(_ ay: Ay) -> Sayfa {
        .islem(Islem(gun: ay == Ay(gun: bugun) ? bugun : ay.gun(1)), yeni: true)
    }

    private func ok(_ simge: String, _ ad: String, _ hedef: Ay, _ aylar: [AyOzeti]) -> some View {
        Button { secilen = hedef } label: {
            Image(systemName: simge).frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .disabled(!aylar.contains { $0.ay == hedef })
        .accessibilityLabel(ad)
    }

    @ViewBuilder private func bolum(_ baslik: String, _ ay: Ay, _ turler: [IslemTuru], _ renk: Color?) -> some View {
        let l = depo.veri.kategoriler(ay, turler)
        if !l.isEmpty {
            let enCok = max(l[0].toplam, 1)
            Section(baslik) {
                ForEach(l) { k in
                    DisclosureGroup {
                        ForEach(k.islemler) { x in islemSatiri(x) }
                    } label: {
                        VStack(spacing: 6) {
                            Satir(ad: k.ad, deger: Bicim.tam(k.toplam))
                            if let renk { Ilerleme(oran: k.toplam / enCok, renk: renk) }
                        }
                    }
                }
            }
        }
    }

    private func islemSatiri(_ x: Islem) -> some View {
        Button { sayfa = .islem(x, yeni: false) } label: {
            HStack {
                Text(Gun.kisa(x.gun) + " · " + (x.aciklama.isEmpty ? x.kategori : x.aciklama))
                Spacer(minLength: 12)
                Text(Bicim.kurus(x.tutar)).monospacedDigit()
            }
            .font(.subheadline)
            .contentShape(Rectangle())
        }
        .foregroundStyle(Color.primary)
        .accessibilityHint("Düzenlemek için dokun")
    }
}
