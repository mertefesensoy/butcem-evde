---
id: SCREEN-FORMS
title: Forms, new record to goal
status: draft
date: 2026-12-30
owner: Mert Efe Şensoy
related: [DESIGN-RULES, SRS]
---

# Forms

[Shared rules](../README.md) · [FR-TRX-006](../../srs/SRS.md#fr-trx-006) · [FR-NUM-002](../../srs/SRS.md#fr-num-002) to [004](../../srs/SRS.md#fr-num-004) · [FR-AST-002](../../srs/SRS.md#fr-ast-002) to [004](../../srs/SRS.md#fr-ast-004)

**What the person wants:** write it down in a few seconds and be sure the app read the number right.

## Every form
- A sheet with its own `NavigationStack` and `Form`, inline title, "Vazgeç" leading and "Kaydet" trailing (`.confirmationAction`). Look at "Kaydet" in the dark picture: its text must not be white on light göl.
- **"Kaydet" is always enabled.** If something is wrong, nothing is saved, the first wrong field gets the focus, its message appears under it in `kotu` with `exclamationmark.circle`, and VoiceOver hears it. No alert for a typing mistake. The message goes when the field changes.
- A failed write is an alert, "Kaydedilmedi", with the reason, and the form stays open with everything in it.
- With changes, a swipe down asks: "Yazdıkların silinsin mi?", "Sil" (destructive) and "Yazmaya devam et".
- An existing record has "Sil" as its last row, red. It deletes at once and the undo bar appears behind the closing sheet: no question, because it can be undone.
- `scrollDismissesKeyboard(.interactively)`. Text fields say what they are for with a prompt in `ikincil`.

### The number field
Name leading, number trailing, `.decimalPad`; at accessibility sizes the field goes under its name. It reads the keypad's own separator.

**The value it understood stands under the field from the first digit,** trailing, `.footnote`, `ikincil`, starting with "=". Its line is always there, empty or not, so nothing jumps.

| Typed | Keypad | App in Turkish | App in English |
|---|---|---|---|
| 12345 | any | = 12.345 TL | = 12,345 TL |
| 1250,5 | "," | = 1.250,50 TL | = 1,250.50 TL |
| 12.345 | "." | = 12,345 | = 12.345 |
| 1.234.5 | "," | Bu sayı iki türlü okunabiliyor. Binlik ayırmadan yaz. | This can be read in two ways. Leave out the thousands separators. |

A field of money ends in TL or dolar, a quantity in nothing. A message takes the place of the understood value and is red only after "Kaydet"; while typing it is `ikincil`. VoiceOver reads the field as "Tutar, 1250,5, okunan 1.250,50 lira".

| What is wrong | Message |
|---|---|
| Empty | Bu alan boş. |
| Not a number | Bu bir sayı olarak okunamadı. |
| Zero or less where more is needed | Sıfırdan büyük bir sayı yaz. |

## Yeni kayıt
Opens at `.large` with the keypad up. On the small iPhone everything down to the chips is above the keypad.

1. **Kind:** segmented, Gider · Gelir · Yatırım · Diğer. Starts at Gider.
2. **Amount:** centred, 56 pt bold through `@ScaledMetric(relativeTo: .largeTitle)`, tabular, "TL" after it at half the size, prompt "0". One line, shrinks to half. Under it the understood value, centred.
3. **Chips:** the first six of MoneyCore's list for this kind (the most used first; for Gider "Diğer" is always the third), wrapping over up to three rows, then "Tüm kategoriler". Sample: Elektrik · Kira · Diğer · Kredi kartı ödemesi · Market · Ulaşım ve araç · Tüm kategoriler. 44 pt tall, capsule, `.body`. Not chosen: primary text on `tertiarySystemFill`. Chosen: `golUstu` on `gol` with a leading `checkmark`.
4. **Tarih:** compact `DatePicker`, today; from a past month in Aylar, that month's first day.
5. **Açıklama:** one line, prompt "İsteğe bağlı".

**Taps after the digits:** chip, Kaydet: 2. Another kind: 3. From the full list: "Tüm kategoriler", the category, Kaydet: 3.

- **"Tüm kategoriler"** pushes a list: "Yeni kategori" as a text field on top, then your own words, then the built-in ones, with search. Choosing one goes back, and it is then the first chip, chosen.
- **Diğer** (kind) adds a menu `Picker` "Hareket türü": Transfer, Yatırım satışı, Devir; footer "Bunlar gelir, gider ve yatırım toplamlarına katılmaz."
- Each kind remembers its own chosen category while the form is open.
- No category on "Kaydet": "Bir kategori seç." under the chips.
- A saved record closes the sheet with a `.success` haptic and nothing else. No drop.
- **Largest text:** the kind is a menu `Picker`; chips are full-width rows, the most used first and "Diğer" second, so both are above the keypad on iPhone 17e; then the rest.
- "Kaydı düzenle" is the same form with the values filled in and the keypad down.

## Varlık
"Yeni varlık" / "Varlığı düzenle". Tür (menu) · Ad veya kod · Para birimi (TL, Dolar) · Adet · Ort. birim maliyet · Güncel birim fiyat · Alınan temettü · for a dollar asset **Alış kuru (TL)** · "Hedef hesabına ait" (toggle; already on when opened from Hedef). Nakit has only Ad, Para birimi, Tutar and the toggle.

- Alış kuru, footer: "Alış günündeki dolar kuru. Bilmiyorsan boş bırak: kâr yalnızca dolar olarak gösterilir." It may stay empty, and never holds today's rate as a suggestion.
- An old dollar asset opens with it empty and "kur bilgisi yok" as the prompt.
- An asset with several purchases shows "3 alım" and its averages. Changing them makes it one purchase; the footer then says "Alımlar tek alım olarak birleşir."

## Alım ekle
Title "Alım ekle", the asset's name as the section's header. Alınan adet · Alış fiyatı (TL or dolar) · Tarih · for a dollar asset Alış kuru (TL). Above the footer, once both numbers are there: "Yeni ort. maliyet" **101,60 TL** (sample: Örnek Hisse A, 400 at 95, plus 100 at 128). Footer: "Aylık yatırım tutarına eklemek için ayrıca kayıt gir."

<a id="prices"></a>
## Fiyatları güncelle
"Dolar kuru (TL)" 40, then "Birim fiyatlar": one field per asset except cash, name and currency as its label ("Örnek Coin, dolar" 7,5), the day of the last change under it ("29 Aralık 2026"). Only a price that changed gets today's date. The form adds no price by itself and says so: "Fiyatları sen yazarsın; uygulama internete bağlanmaz."

## Borç
"Yeni borç" / "Borcu düzenle". Tür (Kredi kartı, Kredi, Diğer) · Ad · Aylık taksit (TL) · Toplam taksit sayısı · İlk ödeme tarihi. Once filled, one row: "4 / 9 ödendi" and "Kalan 12.000 TL". Footer: "Tarihi gelen taksitler ödenmiş sayılır." Not a whole number from 1 to 600: "1 ile 600 arasında bir tam sayı yaz."

## Hedef
"Birikim hedefi": Hedefin adı · Fiyatı (TL) · Elindeki katkı (TL) · Aylık birikim (TL). Footer: "Katkı, örneğin satacağın aracın değeridir ve net varlığına eklenmez. Katkı ve aylık birikim isteğe bağlıdır." A further goal: Hedefin adı · Fiyatı (TL) · Biriken (TL).

## Varlık başına hedef
One field, "Hedef (TL)" 100.000. Footer: "Her hisse, altın, fon ve döviz bu tutara göre ölçülür. Kapatmak için boş bırak."

## Not here
No calculator, no camera, no currency symbol, no suggestion of an amount or a price, no "are you sure", no progress dots, no praise after saving.

## Texts

| Türkçe | English |
|---|---|
| Yazdıkların silinsin mi? | Discard what you typed? |
| Yazmaya devam et | Keep editing |
| Kaydedilmedi | Not saved |
| = %@ | = %@ |
| okunan %@ | read as %@ |
| Bu sayı iki türlü okunabiliyor. Binlik ayırmadan yaz. | This can be read in two ways. Leave out the thousands separators. |
| Bu alan boş. | This field is empty. |
| Bu bir sayı olarak okunamadı. | This can't be read as a number. |
| Sıfırdan büyük bir sayı yaz. | Enter a number above zero. |
| Yeni kayıt | New record |
| Kaydı düzenle | Edit record |
| Tür | Kind |
| Tutar | Amount |
| Kategori | Category |
| Tüm kategoriler | All categories |
| Yeni kategori | New category |
| Bir kategori seç. | Choose a category. |
| Açıklama | Note |
| İsteğe bağlı | Optional |
| Hareket türü | Type of entry |
| Bunlar gelir, gider ve yatırım toplamlarına katılmaz. | These stay out of the income, spending and investing totals. |
| Yeni varlık | New asset |
| Varlığı düzenle | Edit asset |
| Ad veya kod | Name or code |
| Para birimi | Currency |
| Ort. birim maliyet | Avg. unit cost |
| Güncel birim fiyat | Current unit price |
| Alış kuru (TL) | Exchange rate at purchase (TL) |
| Alış günündeki dolar kuru. Bilmiyorsan boş bırak: kâr yalnızca dolar olarak gösterilir. | The dollar rate on the day you bought it. Leave it empty if you don't know it: the gain is then shown in dollars only. |
| Hedef hesabına ait | In the goal account |
| %lld alım | one: %lld purchase / other: %lld purchases |
| Alımlar tek alım olarak birleşir. | The purchases become a single one. |
| Alınan adet | Quantity bought |
| Alış fiyatı (TL) | Purchase price (TL) |
| Alış fiyatı (dolar) | Purchase price (dollars) |
| Yeni ort. maliyet | New avg. cost |
| Aylık yatırım tutarına eklemek için ayrıca kayıt gir. | To count it in the month's investing, add a record too. |
| Dolar kuru (TL) | Dollar rate (TL) |
| Birim fiyatlar | Unit prices |
| %@, %@ | %@, %@ |
| Fiyatları sen yazarsın; uygulama internete bağlanmaz. | You enter the prices; the app never goes online. |
| Yeni borç | New debt |
| Borcu düzenle | Edit debt |
| Ad | Name |
| Aylık taksit (TL) | Monthly instalment (TL) |
| Toplam taksit sayısı | Number of instalments |
| İlk ödeme tarihi | First payment date |
| Kalan %@ | %@ left |
| Tarihi gelen taksitler ödenmiş sayılır. | Instalments count as paid once their date comes. |
| 1 ile 600 arasında bir tam sayı yaz. | Enter a whole number from 1 to 600. |
| Birikim hedefi | Savings goal |
| Hedefin adı | Name of the goal |
| Fiyatı (TL) | Price (TL) |
| Elindeki katkı (TL) | What you already have (TL) |
| Aylık birikim (TL) | Monthly saving (TL) |
| Biriken (TL) | Saved (TL) |
| Katkı, örneğin satacağın aracın değeridir ve net varlığına eklenmez. Katkı ve aylık birikim isteğe bağlıdır. | What you already have is, for example, the value of a car you will sell. It isn't part of your net worth. It and the monthly saving are optional. |
| Hedef (TL) | Target (TL) |
| Her hisse, altın, fon ve döviz bu tutara göre ölçülür. Kapatmak için boş bırak. | Every stock, gold, fund and currency holding is measured against this amount. Leave it empty to turn it off. |

## Backlinks
<!-- backlinks:start -->
- [Design, the rules every screen shares](../README.md)
- [Özet, the summary](ozet.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
