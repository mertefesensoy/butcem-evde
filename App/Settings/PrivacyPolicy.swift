import SwiftUI

/// The privacy policy inside the app, readable without a network and without a published address (App Review 5.1.1).
enum PrivacyPolicy {
    /// One line of the document.
    enum Part: Hashable {
        case title(String), heading(String), paragraph(String), point(String)
    }

    /// What the page shows.
    static let parts: [Part] = read(document)

    /// Reads the few signs of Markdown that the document uses; `**bold**` stays in the texts.
    static func read(_ document: String) -> [Part] {
        document.split(separator: "\n").map { line in
            let text = String(line)
            if text.hasPrefix("# ") { return .title(String(text.dropFirst(2))) }
            if text.hasPrefix("## ") { return .heading(String(text.dropFirst(3))) }
            if text.hasPrefix("- ") { return .point(String(text.dropFirst(2))) }
            return .paragraph(text)
        }
    }

    /// Letter for letter `store/legal/privacy-policy.tr.md`. A test compares the two, so change both.
    static let document = #"""
# Bütçem Evde gizlilik politikası

Yürürlük tarihi: 1 Ocak 2027 · Yayımlayan: Mert Efe Şensoy

**Kısaca:** Bütçem Evde senden hiçbir bilgi toplamaz. Yazdıkların telefonunda kalır.

## Hangi bilgileri yazarsın

Gelir, gider, yatırım, borç ve hedef kayıtları, bunların notları ve ayarların. Hepsini kendin yazarsın. Bir banka hesabı, kart numarası ya da kimlik bilgisi istenmez.

## Nerede durur

- Kayıtların, telefonunun içinde, uygulamanın kendi klasöründe durur. Telefonunda parola varsa, telefon kilitliyken bu dosya okunamaz.
- Araç takımları (widget) için küçük, ayrı bir dosya vardır. İçinde hedefin, net varlığın, eldeki paran, gelecek 62 günün taksitleri ve o günlere yazdığın kayıtların günlük toplamı bulunur. Uygulama kilidi ayarı açıkken bu dosyada tutar ve ad olmaz.
- iPhone'un kendi yedeği (iCloud ya da bilgisayar) açıksa, bu dosyalar başka uygulamalarınki gibi o yedeğe girebilir. O yedeği Apple ve sen yönetirsiniz.

## Kiminle paylaşılır

Kimseyle. Uygulama internete bağlanmaz. Hesap, reklam, analiz ya da izleme yoktur; başka şirketlerin kodunu içermez.

Yalnızca sen istersen bir şey dışarı çıkar:

- **Yedek al** dediğinde bir dosya oluşur ve seçtiğin yere gider. Bu dosya şifreli değildir.
- **Tablo olarak kaydet** dediğinde Aylar bölümündeki bütün kayıtların, notlarıyla birlikte bir dosyaya yazılır ve seçtiğin yere gider. Bu dosya da şifreli değildir.
- **Dosyayı paylaş** düğmesi yalnızca kayıtların açılamadığında çıkar. Kayıtlarının durduğu dosyayı olduğu gibi, şifrelemeden, seçtiğin kişiye ya da uygulamaya verir.
- **Kopyala** dediğinde seçtiğin tutar ya da satır iPhone'unun panosuna yazılır. Diğer cihazlarına gitmez ve on dakika sonra silinir. O sürede, yapıştırdığın uygulama onu okuyabilir.
- **Siri ya da Kestirmeler** ile kayıt eklersen, söylediğini Apple kendi gizlilik kurallarıyla işler. Siri kategorileri tanısın diye uygulama kategori adlarını iPhone'una bildirir; tutarları bildirmez.
- **Destek** satırına dokunduğunda posta uygulaman açılır. Bize yazarsan e-posta adresin ve yazdıkların yalnızca sana cevap vermek için kullanılır.

## İzinler

- **Face ID:** yalnızca uygulama kilidini kullanırsan. Yüzünü iOS tanır; uygulama yalnızca "açıldı" ya da "açılmadı" cevabını alır.
- **Bildirimler:** yalnızca taksit hatırlatmalarını açarsan. Bildirimler telefonunda hazırlanır, içlerinde tutar ya da ad yazmaz.

## Silme

Tek tek kayıtları ya da ayarlardan bütün verilerini silebilirsin. Uygulamayı kaldırınca telefondaki dosyalar da silinir. Kaydettiğin ya da paylaştığın dosyalar senin koyduğun yerde kalır.

## Çocuklar

Uygulama kimseden bilgi toplamadığı için çocuklardan da toplamaz.

## Değişiklikler ve iletişim

Bu metin değişirse yeni tarihiyle aynı adreste yayımlanır. Soruların için: sensoymertefe@gmail.com
"""#
}

/// Where people can ask for help.
enum Support {
    /// The publisher's public address, the same as in the privacy policy and on the support page.
    static let email = "sensoymertefe@gmail.com"
    /// Opens the mail app. Not the support page: this way the app holds no web address at all.
    static let address = URL(string: "mailto:\(email)")
}

/// "Gizlilik politikası", a page of the settings.
struct PrivacyPolicyPage: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.medium) {
                ForEach(Array(PrivacyPolicy.parts.enumerated()), id: \.offset) { row($0.element) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Space.standard)
        }
        .navigationTitle("Gizlilik politikası")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder private func row(_ part: PrivacyPolicy.Part) -> some View {
        switch part {
        case .title(let text): Text(styled(text)).font(.title2.bold()).accessibilityAddTraits(.isHeader)
        case .heading(let text): Text(styled(text)).font(.headline).padding(.top, Space.small).accessibilityAddTraits(.isHeader)
        case .paragraph(let text): Text(styled(text))
        case .point(let text):
            HStack(alignment: .firstTextBaseline, spacing: Space.small) {
                Text(verbatim: "•").accessibilityHidden(true)
                Text(styled(text))
            }
        }
    }

    private func styled(_ text: String) -> AttributedString { (try? AttributedString(markdown: text)) ?? AttributedString(text) }
}
