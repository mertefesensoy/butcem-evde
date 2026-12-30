import Foundation

/// Sayıları telefonun bölgesinden bağımsız olarak Türkçe biçimde yazar ve okur.
enum Bicim {
    private static let tr = Locale(identifier: "tr_TR")
    private static func yaz(_ n: Double, _ enAz: Int, _ enCok: Int) -> String {
        (n == 0 ? 0 : n).formatted(.number.precision(.fractionLength(enAz...enCok)).locale(tr))
    }
    static func tam(_ n: Double) -> String { yaz(n.rounded(), 0, 0) }
    static func tl(_ n: Double) -> String { tam(n) + " TL" }
    static func kurus(_ n: Double) -> String { yaz(n, 2, 2) }
    static func adet(_ n: Double) -> String { yaz(n, 0, 10) }
    static func fiyat(_ n: Double) -> String { abs(n) < 1 && n != 0 ? yaz(n, 0, 10) : kurus(n) }
    static func isaretli(_ n: Double) -> String { (n.rounded() > 0 ? "+" : "") + tam(n) }
    static func yuzde(_ n: Double, isaretli: Bool = false) -> String {
        (n < 0 ? "-" : isaretli && n > 0 ? "+" : "") + "%" + yaz(abs(n) * 100, 1, 1)
    }
    static func yuzde(_ n: Double?) -> String { n.map { yuzde($0) } ?? "-" }
    /// Düzenleme alanında gösterilecek metin; sıfır boş görünür.
    static func alan(_ n: Double) -> String { n == 0 ? "" : adet(n) }

    /// "1.234,56", "1234,56" ve "1234.56" yazımlarını okur. Boş metin için nil döner.
    static func oku(_ s: String) -> Double? {
        var t = s.filter { !$0.isWhitespace && $0 != "₺" && $0 != "$" }
        if t.contains(",") {
            t = t.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".")
        } else if t.range(of: #"^[1-9]\d{0,2}(\.\d{3})+$"#, options: .regularExpression) != nil {
            t = t.replacingOccurrences(of: ".", with: "")
        }
        guard t.range(of: #"^(\d+\.?\d*|\.\d+)$"#, options: .regularExpression) != nil else { return nil }
        return Double(t.hasPrefix(".") ? "0" + t : t.hasSuffix(".") ? t + "0" : t)
    }
}
