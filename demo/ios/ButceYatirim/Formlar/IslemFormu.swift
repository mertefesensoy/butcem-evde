import SwiftUI

struct IslemFormu: View {
    @Environment(Depo.self) private var depo
    @State private var x: Islem
    @State private var tutar: String
    /// Her tür kendi kategorisini hatırlar; tür değişince öncekinin kategorisi taşınmaz.
    @State private var secimler: [IslemTuru: String] = [:]
    private let yeni: Bool

    init(islem: Islem, yeni: Bool) {
        _x = State(initialValue: islem)
        _tutar = State(initialValue: Bicim.alan(islem.tutar))
        self.yeni = yeni
    }

    private static let anaTurler: [IslemTuru] = [.gider, .gelir, .yatirim]
    /// Üst seçimde "Diğer", ayrıntı seçiminde transfer, devir ve satış görünür.
    private var ustSecim: Binding<IslemTuru?> {
        Binding(get: { Self.anaTurler.contains(x.tur) ? x.tur : nil }, set: { x.tur = $0 ?? .transfer })
    }

    var body: some View {
        FormSayfasi(baslik: yeni ? "Yeni kayıt" : "Kaydı düzenle", kaydet: kaydet,
                    sil: yeni ? nil : { [id = x.id] v in v.islemler.cikar(id) }) {
            Section {
                Picker("Tür", selection: ustSecim) {
                    ForEach(Self.anaTurler) { Text($0.rawValue).tag(IslemTuru?.some($0)) }
                    Text("Diğer").tag(IslemTuru?.none)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            Section {
                if ustSecim.wrappedValue == nil {
                    Picker("Hareket türü", selection: $x.tur) {
                        ForEach([IslemTuru.transfer, .satis, .devir]) { Text($0.rawValue).tag($0) }
                    }
                }
                SayiAlani(ad: "Tutar (TL)", metin: $tutar)
                YaziAlani(ad: "Kategori", metin: $x.kategori, ipucu: "Yaz veya seç")
                oneriler
                GunAlani(ad: "Tarih", gun: $x.gun)
                YaziAlani(ad: "Açıklama", metin: $x.aciklama, ipucu: "İsteğe bağlı")
            }
        }
        .onChange(of: x.tur) { eski, yeni in
            secimler[eski] = x.kategori
            x.kategori = secimler[yeni] ?? ""
        }
    }

    private var oneriler: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(depo.veri.kategoriOnerileri(x.tur), id: \.self) { k in
                    Button(k) { x.kategori = k }.buttonStyle(.bordered).buttonBorderShape(.capsule)
                }
            }
        }
    }

    private func kaydet() throws -> (inout Veri) -> Void {
        var y = x
        y.tutar = try sayi(tutar, "Tutar")
        y.kategori = try dolu(x.kategori, "Kategori")
        y.aciklama = String(x.aciklama.trimmingCharacters(in: .whitespacesAndNewlines).prefix(120))
        return { [y] v in v.islemler.koy(y) }
    }
}
