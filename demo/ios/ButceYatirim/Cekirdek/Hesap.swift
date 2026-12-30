import Foundation

struct AyOzeti: Identifiable, Equatable {
    let ay: Ay
    var gelir = 0.0, gider = 0.0, yatirim = 0.0
    var kayitVar = false
    var id: Int { ay.sira }
    var kalan: Double { gelir - gider }
    var tasarruf: Double? { gelir > 0 ? kalan / gelir : nil }
}

struct YilOzeti: Identifiable, Equatable {
    let yil: Int
    var gelir = 0.0, gider = 0.0, yatirim = 0.0
    var aySayisi = 0
    var id: Int { yil }
    var tasarruf: Double? { gelir > 0 ? (gelir - gider) / gelir : nil }
    func ortalama(_ x: Double) -> Double { aySayisi > 0 ? x / Double(aySayisi) : 0 }
}

struct KategoriOzeti: Identifiable {
    let ad: String
    let toplam: Double
    let islemler: [Islem]
    var id: String { ad }
}

struct BorcDurumu: Identifiable {
    let borc: Borc
    let odenen: Int
    var id: String { borc.id }
    var kalanTaksit: Int { borc.taksitSayisi - odenen }
    var kalanTutar: Double { Double(kalanTaksit) * borc.aylik }
    var sonraki: Ay { Ay(gun: borc.ilkOdeme).ekle(odenen) }
    var son: Ay { Ay(gun: borc.ilkOdeme).ekle(borc.taksitSayisi - 1) }
    var oran: Double { Double(odenen) / Double(max(1, borc.taksitSayisi)) }
}

struct AyTutari: Identifiable { let ay: Ay; let tutar: Double; var id: Int { ay.sira } }

extension Borc {
    /// Ödeme günü bugün ya da daha önce olan taksitler ödenmiş sayılır.
    func durum(bugun: String) -> BorcDurumu {
        let ilk = Ay(gun: ilkOdeme), g = Gun.parcalar(ilkOdeme)?.gun ?? 1
        let n = (0..<max(0, taksitSayisi)).prefix { ilk.ekle($0).gun(g) <= bugun }.count
        return BorcDurumu(borc: self, odenen: n)
    }
}

extension Veri {
    // MARK: Varlıklar
    func kur(_ v: Varlik) -> Double { v.birim == .usd ? ayar.dolar : 1 }
    func deger(_ v: Varlik) -> Double { v.adet * v.fiyat * kur(v) }
    func maliyet(_ v: Varlik) -> Double { v.adet * v.ortMaliyet * kur(v) }
    func kar(_ v: Varlik) -> Double { deger(v) - maliyet(v) }
    func karOrani(_ v: Varlik) -> Double? { maliyet(v) > 0 ? kar(v) / maliyet(v) : nil }
    func toplam(_ l: [Varlik]) -> Double { l.reduce(0) { $0 + deger($1) } }
    func sirali(_ l: [Varlik]) -> [Varlik] { l.sorted { deger($0) > deger($1) } }
    func varliklar(_ t: VarlikTuru) -> [Varlik] { sirali(varliklar.filter { !$0.hedefte && $0.tur == t }) }

    /// Kripto, nakit ve hedef hesabı dışındaki ana portföy.
    var portfoy: [Varlik] { sirali(varliklar.filter { !$0.hedefte && $0.tur != .kripto && $0.tur != .nakit }) }
    var hedefVarliklari: [Varlik] { sirali(varliklar.filter(\.hedefte)) }
    var portfoyGetirisi: Double { portfoy.reduce(0) { $0 + kar($1) + $1.temettu * kur($1) } }
    var portfoyHedefi: Double { ayar.varlikHedefi * Double(portfoy.count) }
    var kurEksik: Bool { ayar.dolar <= 0 && varliklar.contains { $0.birim == .usd } }

    // MARK: Borçlar
    func borcDurumlari(bugun: String = Gun.bugun()) -> [BorcDurumu] {
        borclar.map { $0.durum(bugun: bugun) }.sorted { $0.kalanTutar > $1.kalanTutar }
    }
    func kalanBorc(bugun: String = Gun.bugun()) -> Double { borcDurumlari(bugun: bugun).reduce(0) { $0 + $1.kalanTutar } }
    func netVarlik(bugun: String = Gun.bugun()) -> Double { toplam(varliklar) - kalanBorc(bugun: bugun) }
    func kartPlani(bugun: String = Gun.bugun()) -> [AyTutari] {
        var o: [Ay: Double] = [:]
        for d in borcDurumlari(bugun: bugun) where d.borc.tur == .kart {
            for i in 0..<d.kalanTaksit { o[d.sonraki.ekle(i), default: 0] += d.borc.aylik }
        }
        return o.map { AyTutari(ay: $0.key, tutar: $0.value) }.sorted { $0.ay < $1.ay }
    }

    // MARK: Aylar
    /// İlk kayıttan bu aya kadar boş aylar dahil kesintisiz liste.
    func aylar(bugun: String = Gun.bugun()) -> [AyOzeti] {
        var o: [Ay: AyOzeti] = [:]
        for x in islemler {
            var a = o[x.ay] ?? AyOzeti(ay: x.ay)
            a.kayitVar = true
            switch x.tur {
            case .gelir: a.gelir += x.tutar
            case .gider: a.gider += x.tutar
            case .yatirim: a.yatirim += x.tutar
            case .satis, .transfer, .devir: break
            }
            o[x.ay] = a
        }
        let simdi = Ay(gun: bugun)
        let ilk = min(o.keys.min() ?? simdi, simdi), son = max(o.keys.max() ?? simdi, simdi)
        return (ilk.sira...son.sira).map { o[Ay(sira: $0)] ?? AyOzeti(ay: Ay(sira: $0)) }
    }
    func son12(bugun: String = Gun.bugun()) -> [AyOzeti] {
        let simdi = Ay(gun: bugun), l = aylar(bugun: bugun)
        return (0..<12).map { i in let a = simdi.ekle(i - 11); return l.first { $0.ay == a } ?? AyOzeti(ay: a) }
    }
    /// Ortalamalar kayıt girilen ay sayısına bölünür.
    func yillar(bugun: String = Gun.bugun()) -> [YilOzeti] {
        var o: [Int: YilOzeti] = [:]
        for a in aylar(bugun: bugun) where a.kayitVar {
            var y = o[a.ay.yil] ?? YilOzeti(yil: a.ay.yil)
            y.gelir += a.gelir; y.gider += a.gider; y.yatirim += a.yatirim; y.aySayisi += 1
            o[a.ay.yil] = y
        }
        return Array(o.values.sorted { $0.yil < $1.yil }.suffix(2))
    }
    func kategoriler(_ ay: Ay, _ turler: [IslemTuru]) -> [KategoriOzeti] {
        Dictionary(grouping: islemler.filter { $0.ay == ay && turler.contains($0.tur) }, by: \.kategori)
            .map { k, l in KategoriOzeti(ad: k, toplam: l.reduce(0) { $0 + $1.tutar }, islemler: l.sorted { $0.gun < $1.gun }) }
            .sorted { ($0.toplam, $1.ad) > ($1.toplam, $0.ad) }
    }
    /// Önce sık kullandıkların, sonra hazır kategoriler.
    func kategoriOnerileri(_ t: IslemTuru) -> [String] {
        var n: [String: Int] = [:]
        for x in islemler where x.tur == t { n[x.kategori, default: 0] += 1 }
        let sik = n.sorted { ($0.value, $1.key) > ($1.value, $0.key) }.map(\.key)
        var l = Array((sik + t.kategoriler.filter { n[$0] == nil }).filter { $0 != "Diğer" }.prefix(14))
        // Giderlerde "Diğer" her zaman ilk bakışta görünür.
        if t == .gider { l.insert("Diğer", at: min(2, l.count)) }
        return l
    }

    // MARK: Birikim hedefi
    var hedefBirikimi: Double { toplam(hedefVarliklari) }
    var hedefKalan: Double { max(0, ayar.hedefFiyati - ayar.hedefKatki - hedefBirikimi) }
    var hedefOrani: Double { ayar.hedefFiyati > 0 ? (ayar.hedefKatki + hedefBirikimi) / ayar.hedefFiyati : 0 }
    static func sure(kalan: Double, aylik: Double) -> String {
        guard aylik > 0, (kalan / aylik).isFinite, kalan / aylik < 12_000 else { return "-" }
        let n = Int((kalan / aylik).rounded(.up)), y = n / 12, a = n % 12
        return [y > 0 ? "\(y) yıl" : nil, a > 0 ? "\(a) ay" : nil].compactMap { $0 }.joined(separator: " ")
    }
}
