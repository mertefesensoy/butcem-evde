import Foundation

enum IslemTuru: String, Codable, CaseIterable, Identifiable {
    case gider = "Gider", gelir = "Gelir", yatirim = "Yatırım"
    case satis = "Yatırım satışı", transfer = "Transfer", devir = "Devir"
    var id: String { rawValue }

    var kategoriler: [String] {
        switch self {
        case .gelir: ["Maaş", "Ek gelir", "Diğer gelir"]
        case .gider: ["Market", "Kira", "Kredi kartı ödemesi", "Kredi taksiti", "Elektrik", "Su", "Doğal gaz",
                      "Telefon", "İnternet ve TV", "Ulaşım ve araç", "Harçlık", "Sağlık", "Eğitim",
                      "Tatil ve eğlence", "Vergi ve sigorta", "Ev bakım ve eşya", "Nakit harcama",
                      "Banka faizi ve masrafı", "Diğer"]
        case .yatirim: ["Hisse alımı", "Altın alımı", "Döviz alımı", "Yatırım hesabına aktarım", "Diğer yatırım"]
        case .satis: ["Yatırım satışı"]
        case .transfer: ["Hesaplar arası transfer", "Kısa vadeli fon"]
        case .devir: ["Önceki aydan devir"]
        }
    }
}

enum VarlikTuru: String, Codable, CaseIterable, Identifiable {
    case hisse = "Hisse", altin = "Altın", fon = "Fon", doviz = "Döviz"
    case kripto = "Kripto", nakit = "Nakit", diger = "Diğer"
    var id: String { rawValue }
}

enum ParaBirimi: String, Codable, CaseIterable, Identifiable {
    case tl = "TL", usd = "USD"
    var id: String { rawValue }
    var ad: String { self == .tl ? "TL" : "dolar" }
}

enum BorcTuru: String, Codable, CaseIterable, Identifiable {
    case kart = "Kredi kartı", kredi = "Kredi", diger = "Diğer"
    var id: String { rawValue }
}

// Kısa anahtarlar web uygulamasının yedek dosyasıyla aynıdır; iki uygulama birbirinin yedeğini açar.

struct Islem: Codable, Identifiable, Equatable {
    var id = UUID().uuidString
    var gun = Gun.bugun()
    var tur = IslemTuru.gider
    var kategori = ""
    var aciklama = ""
    var tutar = 0.0
    var ay: Ay { Ay(gun: gun) }

    enum CodingKeys: String, CodingKey { case id, gun = "d", tur, kategori = "kat", aciklama = "not", tutar = "a" }
}

struct Varlik: Codable, Identifiable, Equatable {
    var id = UUID().uuidString
    var ad = ""
    var tur = VarlikTuru.hisse
    var birim = ParaBirimi.tl
    var adet = 0.0
    var ortMaliyet = 0.0
    var fiyat = 0.0
    var temettu = 0.0
    var hedefte = false
    var fiyatGunu = ""

    enum CodingKeys: String, CodingKey {
        case id, ad = "k", tur = "s", birim = "cur", adet = "q", ortMaliyet = "o", fiyat = "f"
        case temettu = "t", hedefte = "h", fiyatGunu = "pd"
    }

    func alimEklenmis(adet yeni: Double, fiyat alis: Double) -> Varlik {
        guard adet + yeni > 0 else { return self }
        var v = self
        v.ortMaliyet = (adet * ortMaliyet + yeni * alis) / (adet + yeni)
        v.adet = adet + yeni
        return v
    }
}

struct Borc: Codable, Identifiable, Equatable {
    var id = UUID().uuidString
    var ad = ""
    var tur = BorcTuru.kart
    var taksitSayisi = 1
    var aylik = 0.0
    var ilkOdeme = Gun.bugun()

    enum CodingKeys: String, CodingKey { case id, ad = "k", tur = "o", taksitSayisi = "n", aylik = "a", ilkOdeme = "d" }
}

struct Ayar: Codable, Equatable {
    var id = "genel"
    var dolar = 0.0
    var varlikHedefi = 0.0
    var hedefAdi = ""
    var hedefFiyati = 0.0
    var hedefAylik = 0.0
    var hedefKatki = 0.0

    enum CodingKeys: String, CodingKey {
        case id, dolar = "usd", varlikHedefi = "vh", hedefAdi = "hk", hedefFiyati = "hf", hedefAylik = "hm", hedefKatki = "ha"
    }
}

struct Veri: Codable, Equatable {
    static let guncelSurum = 1
    var surum = Veri.guncelSurum
    var islemler: [Islem] = []
    var varliklar: [Varlik] = []
    var borclar: [Borc] = []
    private var ayarlar: [Ayar] = []

    var ayar: Ayar {
        get { ayarlar.first ?? Ayar() }
        set { ayarlar = [newValue] }
    }
    var bos: Bool { islemler.isEmpty && varliklar.isEmpty && borclar.isEmpty }
    var kayitSayisi: Int { islemler.count + varliklar.count + borclar.count }

    enum CodingKeys: String, CodingKey { case surum, islemler = "tx", varliklar = "as", borclar = "de", ayarlar = "ay" }

    init() {}

    /// Aynı kimlikli kayıtları değiştirir, yenileri ekler.
    mutating func birlestir(_ y: Veri) {
        for x in y.islemler { islemler.koy(x) }
        for x in y.varliklar { varliklar.koy(x) }
        for x in y.borclar { borclar.koy(x) }
        if !y.ayarlar.isEmpty { ayar = y.ayar }
    }
}

extension Array where Element: Identifiable {
    mutating func koy(_ x: Element) {
        if let i = firstIndex(where: { $0.id == x.id }) { self[i] = x } else { append(x) }
    }
    mutating func cikar(_ id: Element.ID) { removeAll { $0.id == id } }
}

// Yedek dosyaları dışarıdan geldiği için eksik ya da bozuk alanlar güvenli değerlere çekilir.
private extension KeyedDecodingContainer {
    func sayi(_ k: Key) -> Double {
        guard let d = try? decode(Double.self, forKey: k), d.isFinite else { return 0 }
        return d
    }
    func yazi(_ k: Key, _ n: Int = 80) -> String { String(((try? decode(String.self, forKey: k)) ?? "").prefix(n)) }
    func kimlik(_ k: Key) -> String { let s = yazi(k); return s.isEmpty ? UUID().uuidString : s }
    func gun(_ k: Key) -> String { let s = yazi(k); return Gun.gecerli(s) ? s : Gun.bugun() }
}

extension Islem {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.kimlik(.id); gun = c.gun(.gun)
        tur = (try? c.decode(IslemTuru.self, forKey: .tur)) ?? .gider
        kategori = c.yazi(.kategori); if kategori.isEmpty { kategori = "Diğer" }
        aciklama = c.yazi(.aciklama, 120); tutar = c.sayi(.tutar)
    }
}
extension Varlik {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.kimlik(.id); ad = c.yazi(.ad); if ad.isEmpty { ad = "Varlık" }
        tur = (try? c.decode(VarlikTuru.self, forKey: .tur)) ?? .diger
        birim = (try? c.decode(ParaBirimi.self, forKey: .birim)) ?? .tl
        adet = c.sayi(.adet); ortMaliyet = c.sayi(.ortMaliyet); fiyat = c.sayi(.fiyat); temettu = c.sayi(.temettu)
        hedefte = (try? c.decode(Bool.self, forKey: .hedefte)) ?? false
        let g = c.yazi(.fiyatGunu); fiyatGunu = Gun.gecerli(g) ? g : ""
    }
}
extension Borc {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = c.kimlik(.id); ad = c.yazi(.ad); if ad.isEmpty { ad = "Borç" }
        tur = (try? c.decode(BorcTuru.self, forKey: .tur)) ?? .diger
        taksitSayisi = Int(min(600, max(1, c.sayi(.taksitSayisi).rounded())))
        aylik = c.sayi(.aylik); ilkOdeme = c.gun(.ilkOdeme)
    }
}
extension Ayar {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        dolar = c.sayi(.dolar); varlikHedefi = c.sayi(.varlikHedefi); hedefAdi = c.yazi(.hedefAdi)
        hedefFiyati = c.sayi(.hedefFiyati); hedefAylik = c.sayi(.hedefAylik); hedefKatki = c.sayi(.hedefKatki)
    }
}
