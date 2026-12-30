import SwiftUI

enum Renk {
    static let gelir = Color("Gelir")
    static let gider = Color("Gider")
    static let yatirim = Color("Yatirim")
    static let kotu = Color("Kotu")
    static func isaret(_ n: Double) -> Color { n < 0 ? kotu : gelir }
}

/// Her sekmenin üstündeki büyük rakam.
struct BuyukRakam: View {
    let baslik: String
    let deger: String
    let aciklama: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(baslik).font(.subheadline).foregroundStyle(.secondary)
            Text(deger).font(.largeTitle.bold()).monospacedDigit().minimumScaleFactor(0.5).lineLimit(1)
            Text(aciklama).font(.subheadline).foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

struct Satir: View {
    let ad: String
    let deger: String
    var renk: Color = .primary
    var nokta: Color?

    var body: some View {
        HStack {
            if let nokta { Circle().fill(nokta).frame(width: 10, height: 10).accessibilityHidden(true) }
            Text(ad)
            Spacer(minLength: 12)
            Text(deger).fontWeight(.semibold).monospacedDigit().foregroundStyle(renk)
        }
        .accessibilityElement(children: .combine)
    }
}

struct Ilerleme: View {
    let oran: Double
    var renk: Color = .accentColor

    var body: some View {
        ProgressView(value: min(1, max(0, oran.isFinite ? oran : 0))).tint(renk).accessibilityHidden(true)
    }
}

struct AyKutulari: View {
    let ay: AyOzeti

    var body: some View {
        Grid(horizontalSpacing: 16, verticalSpacing: 14) {
            GridRow {
                kutu("Gelir", Bicim.tam(ay.gelir), Renk.gelir)
                kutu("Gider", Bicim.tam(ay.gider), Renk.gider)
            }
            GridRow {
                kutu("Yatırım", Bicim.tam(ay.yatirim), Renk.yatirim)
                kutu("Tasarruf oranı", Bicim.yuzde(ay.tasarruf), nil)
            }
        }
        .padding(.vertical, 6)
    }

    private func kutu(_ ad: String, _ deger: String, _ renk: Color?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                if let renk { Circle().fill(renk).frame(width: 10, height: 10) }
                Text(ad).font(.subheadline).foregroundStyle(.secondary)
            }
            Text(deger).font(.title3.bold()).monospacedDigit().minimumScaleFactor(0.6).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// Örnek veriler açıkken her sekmede görünür.
struct OrnekUyarisi: View {
    @Environment(Depo.self) private var depo

    var body: some View {
        if depo.ornek {
            Section {
                Text("Örnek verilere bakıyorsun. Hiçbiri gerçek değil, değişiklikler kaydedilmez.").font(.subheadline)
                Button("Örneği kapat") { depo.ornegiKapat() }
            }
        }
    }
}

struct KurUyarisi: View {
    @Environment(Depo.self) private var depo
    let kurGir: () -> Void

    var body: some View {
        if depo.veri.kurEksik {
            Section {
                Text("Dolarla tuttuğun varlıklar var ama dolar kuru girilmemiş, bu yüzden toplamlara katılmıyorlar.")
                    .font(.subheadline)
                Button("Kuru gir", action: kurGir)
            }
        }
    }
}

// MARK: Formların açılması

enum Sayfa: Identifiable {
    case islem(Islem, yeni: Bool)
    case varlik(Varlik, yeni: Bool)
    case alim(Varlik)
    case borc(Borc, yeni: Bool)
    case hedef, varlikHedefi, fiyatlar, ayarlar

    var id: String {
        switch self {
        case .islem(let x, _): "islem" + x.id
        case .varlik(let x, _): "varlik" + x.id
        case .alim(let x): "alim" + x.id
        case .borc(let x, _): "borc" + x.id
        case .hedef: "hedef"
        case .varlikHedefi: "varlikHedefi"
        case .fiyatlar: "fiyatlar"
        case .ayarlar: "ayarlar"
        }
    }
}

private struct SayfaDuzeni: ViewModifier {
    @Binding var sayfa: Sayfa?
    let ekleAdi: String
    let ekle: () -> Sayfa

    func body(content: Content) -> some View {
        content
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Ayarlar", systemImage: "gearshape") { sayfa = .ayarlar }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(ekleAdi, systemImage: "plus") { sayfa = ekle() }
                }
            }
            .sheet(item: $sayfa) { form($0) }
    }

    @ViewBuilder private func form(_ s: Sayfa) -> some View {
        switch s {
        case .islem(let x, let yeni): IslemFormu(islem: x, yeni: yeni)
        case .varlik(let x, let yeni): VarlikFormu(varlik: x, yeni: yeni)
        case .alim(let x): AlimFormu(varlik: x)
        case .borc(let x, let yeni): BorcFormu(borc: x, yeni: yeni)
        case .hedef: HedefFormu()
        case .varlikHedefi: VarlikHedefiFormu()
        case .fiyatlar: FiyatFormu()
        case .ayarlar: AyarlarEkrani()
        }
    }
}

extension View {
    func sayfaDuzeni(_ sayfa: Binding<Sayfa?>, ekleAdi: String, ekle: @escaping () -> Sayfa) -> some View {
        modifier(SayfaDuzeni(sayfa: sayfa, ekleAdi: ekleAdi, ekle: ekle))
    }
}
