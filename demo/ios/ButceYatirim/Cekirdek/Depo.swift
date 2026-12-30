import Foundation
import Observation

struct DepoHatasi: LocalizedError {
    let errorDescription: String?
    init(_ m: String) { errorDescription = m }
}

/// Verileri yalnızca bu telefonda, uygulamanın kendi klasöründeki bir dosyada tutar.
@MainActor @Observable
final class Depo {
    private(set) var veri = Veri()
    private(set) var ornek = false
    var hata: String?

    @ObservationIgnored private var gercek: Veri?
    @ObservationIgnored private var kilitli = false
    @ObservationIgnored private let dosya: URL

    init(dosya: URL? = nil) {
        self.dosya = dosya ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("butce.json")
        yukle()
    }

    private func yukle() {
        guard FileManager.default.fileExists(atPath: dosya.path) else { return }
        do {
            veri = try Self.coz(Data(contentsOf: dosya))
        } catch {
            // Okunamayan dosyanın üzerine yazılmaz, yoksa kayıtlar kaybolur.
            kilitli = true
            hata = "Kayıtların okunamadı. Uygulamayı kapatıp yeniden aç. Verilerin korunması için şimdilik kayıt yapılmayacak."
        }
    }

    /// Önce dosyaya yazar, başarılı olursa ekrana yansıtır.
    @discardableResult
    func degistir(_ is_: (inout Veri) -> Void) -> Bool {
        var y = veri
        is_(&y)
        if !ornek {
            do { try yaz(y) } catch {
                hata = (error as? DepoHatasi)?.errorDescription ?? "Kaydedilemedi. Telefonunda boş alan olduğundan emin ol."
                return false
            }
        }
        veri = y
        return true
    }

    private func yaz(_ v: Veri) throws {
        if kilitli { throw DepoHatasi("Kayıtların okunamadığı için değişiklik yapılamıyor. Uygulamayı yeniden aç.") }
        try FileManager.default.createDirectory(at: dosya.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Self.yedek(v).write(to: dosya, options: .atomic)
    }

    // MARK: Örnek veriler
    func ornegiAc() {
        guard !ornek else { return }
        gercek = veri; ornek = true; veri = .ornek()
    }
    func ornegiKapat() {
        guard ornek else { return }
        veri = gercek ?? Veri(); gercek = nil; ornek = false
    }

    // MARK: Yedek
    static func yedek(_ v: Veri) throws -> Data {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try e.encode(v)
    }
    static func coz(_ d: Data) throws -> Veri {
        guard let v = try? JSONDecoder().decode(Veri.self, from: d), v.surum == Veri.guncelSurum else {
            throw DepoHatasi("Bu dosya bu uygulamanın yedeği değil.")
        }
        return v
    }
}
