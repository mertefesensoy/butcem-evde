import SwiftUI

struct SayiAlani: View {
    let ad: String
    @Binding var metin: String

    var body: some View {
        LabeledContent(ad) {
            TextField(ad, text: $metin, prompt: Text("0"))
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
        }
    }
}

struct YaziAlani: View {
    let ad: String
    @Binding var metin: String
    var ipucu = ""

    var body: some View {
        LabeledContent(ad) {
            TextField(ad, text: $metin, prompt: Text(ipucu)).multilineTextAlignment(.trailing)
        }
    }
}

struct GunAlani: View {
    let ad: String
    @Binding var gun: String

    var body: some View {
        DatePicker(ad, selection: Binding(get: { Gun.tarih(gun) }, set: { gun = Gun.metin($0) }), displayedComponents: .date)
    }
}

/// Alan adını hata iletisinde kullanarak metinden sayı okur.
func sayi(_ metin: String, _ ad: String, zorunlu: Bool = true) throws -> Double {
    if metin.trimmingCharacters(in: .whitespaces).isEmpty, !zorunlu { return 0 }
    guard let n = Bicim.oku(metin), n > 0 || !zorunlu else { throw DepoHatasi("\(ad) için geçerli bir sayı gir.") }
    return n
}

func dolu(_ metin: String, _ ad: String) throws -> String {
    let t = metin.trimmingCharacters(in: .whitespacesAndNewlines)
    if t.isEmpty { throw DepoHatasi("\(ad) boş olamaz.") }
    return String(t.prefix(80))
}

/// Vazgeç ve Kaydet düğmeleriyle ortak form iskeleti.
struct FormSayfasi<Icerik: View>: View {
    @Environment(\.dismiss) private var kapat
    @Environment(Depo.self) private var depo
    @State private var hata: String?
    @State private var silinsinMi = false

    let baslik: String
    /// Girilenleri denetler ve uygulanacak değişikliği döndürür.
    let kaydet: () throws -> (inout Veri) -> Void
    var sil: ((inout Veri) -> Void)?
    @ViewBuilder let icerik: Icerik

    var body: some View {
        NavigationStack {
            Form {
                icerik
                if sil != nil {
                    Section {
                        Button("Sil", role: .destructive) { silinsinMi = true }.frame(maxWidth: .infinity)
                    }
                }
            }
            .navigationTitle(baslik)
            .navigationBarTitleDisplayMode(.inline)
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Vazgeç") { kapat() } }
                ToolbarItem(placement: .confirmationAction) { Button("Kaydet", action: dene) }
            }
            .alert("Kaydedilmedi", isPresented: Binding(get: { hata != nil }, set: { if !$0 { hata = nil } })) {
                Button("Tamam", role: .cancel) {}
            } message: {
                Text(hata ?? "")
            }
            .confirmationDialog("Bu kayıt silinsin mi?", isPresented: $silinsinMi, titleVisibility: .visible) {
                Button("Sil", role: .destructive) { if let sil { uygula(sil) } }
                Button("Vazgeç", role: .cancel) {}
            }
        }
    }

    private func dene() {
        do { uygula(try kaydet()) } catch { hata = error.localizedDescription }
    }

    private func uygula(_ degisiklik: (inout Veri) -> Void) {
        if depo.degistir(degisiklik) {
            kapat()
        } else {
            hata = depo.hata
            depo.hata = nil
        }
    }
}
