import SwiftUI
import UniformTypeIdentifiers

struct YedekBelgesi: FileDocument {
    static let readableContentTypes: [UTType] = [.json]
    let veri: Data

    init(veri: Data) { self.veri = veri }
    init(configuration: ReadConfiguration) throws { veri = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: veri) }
}

struct AyarlarEkrani: View {
    @Environment(Depo.self) private var depo
    @Environment(\.dismiss) private var kapat
    @State private var belge: YedekBelgesi?
    @State private var aktariliyor = false
    @State private var yukleniyor = false
    @State private var silinsinMi = false
    @State private var ileti: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Button("Yedek al", systemImage: "square.and.arrow.up", action: yedekAl)
                    Button("Yedek yükle", systemImage: "square.and.arrow.down") { yukleniyor = true }
                } header: {
                    Text("Yedek")
                } footer: {
                    Text("Web uygulamasından indirdiğin yedeği de buradan yükleyebilirsin.")
                }
                Section("Gizlilik") {
                    Text("Kayıtların bu telefonda saklanır, geliştiriciye ya da başka bir sunucuya gönderilmez. Telefonunun iCloud yedeği açıksa o yedeğe dahil olur.")
                        .font(.subheadline)
                }
                if !depo.ornek {
                    Section {
                        Button("Bütün verilerimi sil", role: .destructive) { silinsinMi = true }
                    } footer: {
                        Text("Silinen kayıtlar geri alınamaz. Önce yedek al.")
                    }
                }
            }
            .navigationTitle("Ayarlar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Bitti") { kapat() } } }
            .fileExporter(isPresented: $aktariliyor, document: belge, contentType: .json,
                          defaultFilename: "butce-yedek-\(Gun.bugun())") { sonuc in
                switch sonuc {
                case .success: ileti = "Yedek kaydedildi."
                case .failure(let h): ileti = h.localizedDescription
                }
            }
            .fileImporter(isPresented: $yukleniyor, allowedContentTypes: [.json]) { sonuc in yukle(sonuc) }
            .confirmationDialog("Bütün verilerin silinsin mi?", isPresented: $silinsinMi, titleVisibility: .visible) {
                Button("Hepsini sil", role: .destructive) { bildir(depo.degistir { $0 = Veri() }, "Bütün verilerin silindi.") }
                Button("Vazgeç", role: .cancel) {}
            }
            .alert("Ayarlar", isPresented: Binding(get: { ileti != nil }, set: { if !$0 { ileti = nil } })) {
                Button("Tamam", role: .cancel) {}
            } message: {
                Text(ileti ?? "")
            }
        }
    }

    private func bildir(_ oldu: Bool, _ metin: String) {
        ileti = oldu ? metin : depo.hata
        depo.hata = nil
    }

    private func yedekAl() {
        do {
            belge = YedekBelgesi(veri: try Depo.yedek(depo.veri))
            aktariliyor = true
        } catch { ileti = "Yedek hazırlanamadı." }
    }

    private func yukle(_ sonuc: Result<URL, Error>) {
        do {
            let u = try sonuc.get()
            let izin = u.startAccessingSecurityScopedResource()
            defer { if izin { u.stopAccessingSecurityScopedResource() } }
            let y = try Depo.coz(Data(contentsOf: u))
            bildir(depo.degistir { $0.birlestir(y) }, "\(y.kayitSayisi) kayıt yüklendi.")
        } catch { ileti = error.localizedDescription }
    }
}
