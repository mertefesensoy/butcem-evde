---
id: BABAM-ICIN
title: Babam için
status: draft
date: 2026-12-30
owner: Mert Efe Şensoy
related: [IMPL-2026-12-30-demo-baseline]
---

# Babam için: uygulamana ne oldu?

Yazdığın bütçe uygulaması artık **Bütçem Evde** adında bir iPhone uygulamasına dönüşüyor. Hesap kuralları senin kuralların. Bu sayfa neyin değiştiğini, nedenini ve senin verdiğin adların yeni kodda nerede olduğunu anlatır.

Senin kodun `demo/` klasöründe, tek harfi değişmeden duruyor.

## Önce iyi haber

Ekranların bugüne kadar gerçek iPhone araçlarıyla hiç derlenmemişti. Bu gece ilk kez derlendi ve **hiçbir satırına dokunmadan çalıştı**: testlerin geçti, beş sekmenin resmi çekildi. Örnek verilerin sonuçları da aynı: net varlık 214.400, portföy 188.200, getiri 25.100, kalan borç 70.100, hedefe kalan 504.700.

![Senin uygulaman, ilk kez iPhone'da](pictures/before/demo-iphone-17e.jpg)

## Değişmeyen kurallar

- Yatırım gider sayılmaz.
- Satış, transfer ve devir toplamlara girmez.
- Vadesi bugün olan taksit ödenmiş sayılır.
- Ayın 31'i, kısa aylarda son güne çekilir.
- Yıllık ortalama, kayıt girilen ay sayısına bölünür.
- Kart taksitleri ayrıca gider olarak yazılmaz.

## Değişenler ve nedenleri

| Eskiden | Şimdi | Neden |
|---|---|---|
| Dolarla alınan varlığın maliyeti bugünkü kurla hesaplanıyordu | Her alımın kuru ayrı saklanıyor | Bugünkü kur kullanılınca kurdan gelen kazanç görünmüyordu. Eski kayıtlarda kur yoksa uygulama tahmin etmiyor, "kur bilgisi yok" diyor |
| "12.345" yazınca 12345 okunuyordu | Telefonun klavyesindeki ayraca göre okunuyor ve yazarken anlaşılan sayı gösteriliyor | Klavyesinde yalnızca nokta olan birinin 12,345 adet fonu on iki bin olabiliyordu |
| Para, bilgisayarın yaklaşık sayılarıyla tutuluyordu (`Double`) | Tam ondalık sayılarla tutuluyor (`Decimal`) | Yaklaşık sayılarda küçük farklar birikir: 0,1 ile 0,2 toplanınca tam 0,3 çıkmaz |
| "Gider", "Hisse" gibi sözcükler hem ekranda hem dosyada aynıydı | Dosyada yine senin sözcüklerin var, ekrandaki yazı ayrı | Uygulamaya bir gün başka bir dil eklenirse eski yedekler bozulmasın diye |
| Yedek yüklenince kayıtlar hemen birleşiyordu | Önce neyin ekleneceği ve değişeceği gösteriliyor | Yanlış dosya seçince ayarların haber vermeden değişiyordu |
| Dosyanın koruması açıkça seçilmemişti | Dosya, telefon kilitliyken okunamıyor | Kilit ekranı araçları yalnızca küçük, ayrı bir özet dosyasını okuyor |

Bu altı sorunun her biri, senin koduna dokunmadan, önce bir testle gösterildi, sonra düzeltildi.

## Yedeklerin

- Web sürümünün ve eski uygulamanın yedekleri açılır, buradan alınan yedekler de onlarda açılır. Dosyadaki kısa adlar (`tx`, `as`, `de`, `ay` ve diğerleri) aynı kaldı.
- Bir fark var: web sürümü tanımadığı alanları siliyor. Alım kurlarını içeren bir yedeği web sürümünde açıp yeniden kaydedersen kurlar gider ve uygulama yeniden "kur bilgisi yok" der.

## Senin adların, yeni adlar

Kod İngilizceye çevrildi. Karşılıkları:

| Senin adın | Yeni adı | Ne işe yarar |
|---|---|---|
| `Veri` | `Ledger` | Bütün kayıtların |
| `Islem`, `IslemTuru` | `LedgerTransaction`, `TransactionKind` | Gelir, gider ve ötekiler |
| `Varlik`, `VarlikTuru` | `Asset`, `AssetKind` | Hisse, altın, fon ve ötekiler |
| yoktu | `Lot` | Tek bir alım: gün, adet, fiyat, kur |
| `Borc`, `BorcTuru`, `BorcDurumu` | `Debt`, `DebtKind`, `DebtStatus` | Taksitler ve ne kadarının ödendiği |
| `Ayar` | `LedgerSettings` ve `Goal` | Dolar kuru, hedefler |
| `Ay`, `Gun` | `Month`, `Day` | Takvim |
| `Bicim` | `NumberFormat`, `NumberInput` | Sayıları yazmak ve okumak |
| `Depo` | `LedgerStore` ve `AppModel` | Dosyaya yazmak, ekrana vermek |
| `Veri.ornek()` | `Ledger.sample(today:language:)` | Örnek veriler |
| `birlestir` | `RestorePlan` | Yedek yüklemek |
| `netVarlik` | `netWorth(today:)` | Net varlık |
| `portfoy`, `portfoyGetirisi` | `portfolio`, `totalReturn` | Portföy ve getirisi |
| `maliyet`, `kar` | `cost`, `gain` | Maliyet ve kazanç |
| `alimEklenmis` | `adding(_:)` | Yeni alım eklemek |
| `kalanBorc`, `kartPlani` | `remainingDebt(today:)`, `cardPlan` | Kalan borç, kart planı |
| `aylar`, `son12`, `yillar` | `months`, `lastTwelveMonths`, `years` | Ay ve yıl özetleri |
| `kategoriOnerileri` | `suggestedCategories(for:)` | Sık kullandığın kategoriler |
| `hedefKalan`, `hedefOrani`, `sure` | `remaining`, `ratio`, `timeLeft` | Hedefe kalan, oran, süre |

Kuralların hepsi `Packages/MoneyCore` klasöründe. İçinde ekranla ilgili hiçbir şey yok.

## Backlinks
<!-- backlinks:start -->
- [Documentation map](README.md)
<!-- backlinks:end -->
