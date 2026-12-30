# Bütçe ve yatırım: geliştirici notları

Kişisel bütçe, portföy, birikim hedefi ve taksit takibi. Arayüz Türkçe. Pakette kişisel veri yoktur; örnek veriler uydurmadır.

| Klasör | İçerik |
| --- | --- |
| `ios/` | SwiftUI uygulaması, Xcode projesi, testler, GitHub Actions tarifi |
| `web/index.html` | Aynı uygulamanın tek dosyalık web sürümü. Tasarım ve davranış için başvuru kaynağı |

## Önce bunu bilin: neyin denendiği

- `Cekirdek` klasörü ve testler Linux'ta Swift 6.1.3 ile derlendi, testler geçti.
- **SwiftUI ekranları gerçek iOS SDK'sıyla hiç derlenmedi.** Yalnızca söz dizimi denetlendi ve elle yazılmış taslak bir SwiftUI modülüne karşı tür denetimi yapıldı. İlk derlemede düzeltme gerekebilir.
- `project.pbxproj` elle üretildi. `plutil -lint` ve `xcodeproj` gem'i sorunsuz okudu, Xcode'da açılmadı.
- GitHub Actions tarifi hiç çalıştırılmadı.
- Web sürümü Chromium'da telefon boyutunda denendi, gerçek iPhone'da denenmedi.

## Başlangıç

Gerekenler: Xcode 16+ (proje biçimi 77, eşzamanlı klasörler), iOS 17+. Dış bağımlılık yok.

1. `ios/ButceYatirim.xcodeproj` dosyasını açın.
2. Her iki hedefte de Team seçin; `com.example.butceyatirim` ve `com.example.butceyatirim.tests` kimliklerini değiştirin.
3. ⌘U ile testleri, ⌘R ile uygulamayı çalıştırın. `testWebYedekDosyasi`, `WEB_YEDEK` ortam değişkeni verilmezse atlanır.

Yeni `.swift` dosyaları klasöre konunca projeye kendiliğinden girer.

DEBUG derlemesinde `-ornek 1 -sekme 0..4` başlatma değişkenleri örnek verileri ve istenen sekmeyi açar.

## Yapı (`ios/ButceYatirim`)

- `Cekirdek/Modeller.swift`: Codable modeller ve hataya dayanıklı çözümleme
- `Cekirdek/Hesap.swift`: bütün hesaplar (`Veri` ve `Borc` uzantıları)
- `Cekirdek/Takvim.swift`: saat diliminden bağımsız `Ay` ve `Gun`
- `Cekirdek/Bicim.swift`: Türkçe sayı yazma ve okuma
- `Cekirdek/Depo.swift`: `@Observable` depo; Application Support içinde `butce.json`. Okunamayan dosyanın üzerine yazmaz
- `Ekranlar/`: beş sekme, ayarlar, ortak parçalar. Formlar `Sayfa` enum'u ile açılır
- `Formlar/`: `FormSayfasi` ortak iskelettir

## Hesap kuralları

- Net varlık = bütün varlıklar − kalan taksitler. Hedefteki "elindeki katkı" net varlığa girmez.
- Tasarruf oranı = (gelir − gider) / gelir. Yatırım gider sayılmaz.
- Yatırım satışı, transfer ve devir; gelir, gider ve yatırım toplamlarına girmez.
- Portföy getirisi = kâr/zarar + alınan temettü. Kripto, nakit ve hedef hesabı ana portföyün dışındadır.
- Ödeme günü bugün ya da daha önce olan taksit ödenmiş sayılır. Ayın 31'i kısa aylarda son güne çekilir.
- Yıllık ortalamalar kayıt girilen ay sayısına bölünür.
- Kart taksitleri ayrıca gider girilmez; kredi kartı ödemesinin içindedir.

## Yedek biçimi (web ve iOS ortak)

`{"surum":1,"tx":[],"as":[],"de":[],"ay":[]}`

- `tx`: `id, d` gün, `tur, kat, not, a` tutar
- `as`: `id, k` ad, `s` tür, `cur` TL/USD, `q` adet, `o` ort. maliyet, `f` fiyat, `t` temettü, `h` hedefte mi, `pd` fiyat günü
- `de`: `id, k` ad, `o` tür, `n` taksit sayısı, `a` aylık, `d` ilk ödeme
- `ay`: `id:"genel", usd` kur, `vh` varlık hedefi, `hk/hf/hm/ha` hedefin adı, fiyatı, aylığı, katkısı

Alan adlarını ya da anlamlarını değiştirirseniz `surum` değerini artırıp geçiş yazın.

## TestFlight ve App Store

1. Apple Developer Program üyeliği gerekir. App Store Connect'te aynı Bundle ID ile uygulama kaydı açın.
2. Hedef olarak Any iOS Device seçin, Product > Archive, sonra Distribute App. Her yüklemede `CURRENT_PROJECT_VERSION` artmalıdır.
3. Apple yüklemelerde güncel bir SDK ister. Yüklemeden önce App Store Connect'in o günkü asgari Xcode sürümünü kontrol edin.
4. App Store için gizlilik politikası adresi, destek adresi ve ekran görüntüleri gerekir. Uygulama ağa bağlanmaz ve veri toplamaz; `PrivacyInfo.xcprivacy` buna göredir. Sunucu ya da analiz eklerseniz güncelleyin.

GitHub'da derlemek için `ios/` klasörünün **içeriğini** deponun köküne koyun; `.github/workflows/ios.yml` derler, test eder ve simülatör görüntülerini alır. Tarif imzalama ve TestFlight yüklemesi içermez.

## Bilinen eksikler

- Hisse, altın ve kur fiyatları elle girilir.
- iCloud eşitlemesi, Face ID kilidi ve bildirim yok. Yalnızca iPhone ve dikey ekran.
- Tutarlar `Double` olarak tutulur.
- Çalışmanın aslı olan Excel dosyası parolalı olduğu için incelenemedi; uygulama ondan türetilen HTML sayfasına dayanır.

## Web sürümü

`web/index.html` tarayıcıda doğrudan açılır ve kayıtları `localStorage`'da tutar. Claude'da yayımlanan kopyası aynı dosyadır; orada `window.claude` üzerinden kişiye özel veritabanını kullanır.
