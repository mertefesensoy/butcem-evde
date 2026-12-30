# Bütçe ve yatırım (iOS)

SwiftUI ile yazılmış bütçe, portföy, birikim hedefi ve taksit takibi. iPhone, iOS 17 ve üstü. Dış kütüphane yok.

## Telefona yükleme

1. Mac'te Xcode 16 ya da daha yenisiyle `ButceYatirim.xcodeproj` dosyasını açın.
2. Sol üstte mavi proje simgesini, sonra **ButceYatirim** hedefini seçin. **Signing & Capabilities** sekmesinde **Team** olarak Apple hesabınızı seçin.
3. **Bundle Identifier** alanındaki `com.example.butceyatirim` yerine size özgü bir ad yazın, örneğin `com.adiniz.butce`.
4. iPhone'u kabloyla bağlayın, üstteki listeden seçin ve ▶ düğmesine basın.
5. Telefon isterse Ayarlar > Gizlilik ve Güvenlik altında Geliştirici Modu'nu açın.

Ücretsiz Apple hesabıyla yüklenen uygulama 7 gün sonra yeniden yüklenmelidir. App Store ve TestFlight için ücretli geliştirici hesabı gerekir.

Testler: Xcode'da ⌘U.

## Klasörler

- `ButceYatirim/Cekirdek`: veri modeli, hesaplar, sayı biçimi, saklama
- `ButceYatirim/Ekranlar`: beş sekme ve ayarlar
- `ButceYatirim/Formlar`: ekleme ve düzenleme formları
- `ButceYatirimTests`: hesap ve saklama testleri

Veriler uygulamanın kendi klasöründe `butce.json` dosyasında durur. Yedek dosyası web uygulamasıyla aynı biçimdedir.
