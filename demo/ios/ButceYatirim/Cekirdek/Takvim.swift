import Foundation

/// Takvim ayı. Saat diliminden etkilenmemesi için tarih yerine yıl ve ay tutar.
struct Ay: Hashable, Comparable, Identifiable {
    let sira: Int // yıl * 12 + (ay - 1)

    init(sira: Int) { self.sira = sira }
    init(yil: Int, ay: Int) { sira = yil * 12 + ay - 1 }
    init(gun: String) {
        let g = Gun.gecerli(gun) ? gun : Gun.bugun()
        self.init(yil: Int(g.prefix(4)) ?? 2000, ay: Int(g.dropFirst(5).prefix(2)) ?? 1)
    }

    var id: Int { sira }
    var yil: Int { sira / 12 }
    var ay: Int { sira % 12 + 1 }
    var ad: String { "\(Self.adlar[ay - 1]) \(yil)" }
    var kisaAd: String { String(Self.adlar[ay - 1].prefix(3)) }
    var gunSayisi: Int {
        if ay == 2 { return (yil % 4 == 0 && yil % 100 != 0) || yil % 400 == 0 ? 29 : 28 }
        return [4, 6, 9, 11].contains(ay) ? 30 : 31
    }

    func ekle(_ n: Int) -> Ay { Ay(sira: sira + n) }
    /// Ay o kadar gün içermiyorsa son güne çeker (31 Ocak -> 28 Şubat).
    func gun(_ n: Int) -> String { Gun.yaz(yil, ay, min(n, gunSayisi)) }
    static func < (a: Ay, b: Ay) -> Bool { a.sira < b.sira }

    static let adlar = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran",
                        "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"]
}

/// Günler "2027-01-31" biçiminde saklanır; metin sırası tarih sırasıyla aynıdır.
enum Gun {
    private static var takvim: Calendar { Calendar(identifier: .gregorian) }

    static func yaz(_ y: Int, _ a: Int, _ g: Int) -> String { String(format: "%04d-%02d-%02d", y, a, g) }
    static func bugun() -> String { metin(Date()) }
    static func metin(_ d: Date) -> String {
        let c = takvim.dateComponents([.year, .month, .day], from: d)
        return yaz(c.year ?? 2000, c.month ?? 1, c.day ?? 1)
    }
    static func parcalar(_ s: String) -> (yil: Int, ay: Int, gun: Int)? {
        let p = s.split(separator: "-", omittingEmptySubsequences: false)
        guard p.count == 3, p[0].count == 4, p[1].count == 2, p[2].count == 2,
              let y = Int(p[0]), let a = Int(p[1]), let g = Int(p[2]),
              y > 0, (1...12).contains(a), g >= 1, g <= Ay(yil: y, ay: a).gunSayisi else { return nil }
        return (y, a, g)
    }
    static func gecerli(_ s: String) -> Bool { parcalar(s) != nil }
    static func tarih(_ s: String) -> Date {
        guard let p = parcalar(s) else { return Date() }
        return takvim.date(from: DateComponents(year: p.yil, month: p.ay, day: p.gun, hour: 12)) ?? Date()
    }
    static func kisa(_ s: String) -> String {
        guard let p = parcalar(s) else { return "" }
        return "\(p.gun) \(Ay.adlar[p.ay - 1])"
    }
}
