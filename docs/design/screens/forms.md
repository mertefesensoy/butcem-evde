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
- With changes, a swipe down does nothing (`interactiveDismissDisabled(hasChanges)`; iOS doesn't tell the app that someone tried) and "Vazgeç" asks: "Yazdıkların silinsin mi?", "Sil" (destructive) and "Yazmaya devam et". Without changes both just close.
- An existing record has "Sil" as its last row, red. It [asks](states.md#deleting), then the sheet closes and the undo bar appears behind it.
- **Above the keyboard** a form with several fields to type in has "Önceki", "Sonraki" (arrows) and "Bitti", because the number pad has no key that goes on. The bar is the app's own (`KeyboardBar`), in the lower inset: iOS 26 drew nothing in the place iOS has for it when a sheet opened with the keyboard up. Its text stops growing at xxxLarge, or nothing of the form would be left above it. Not in Yeni kayıt: there the bar would cover the categories. A tap beside the chips closes the pad, and so does a category once the amount is written; before that the amount comes next.
- **An empty number field** has its hint as VoiceOver's value: "Alış kuru (TL), İsteğe bağlı".
- `scrollDismissesKeyboard(.interactively)`. Text fields say what they are for with a prompt in `ikincil`; a field with its name beside it has no prompt, or it would say the name twice.
- A choice is a `Picker` with `.menu` written out, so that its value is in `gol`. The style a form chooses by itself is iOS's light grey, 3.4:1. `ChoiceRow` stands it beside or under its name like every field, and takes away the 12 points by which iOS insets a menu's label.
- A date stands on one line with its name, and under it only at accessibility sizes. Its calendar ends one year after today ([FR-CAL-003](../../srs/SRS.md#fr-cal-003)). For a record that already lies further ahead it ends on that record's own day, because iOS shows a day outside the range as another one.

### The number field
Name leading, number trailing, `.decimalPad`; at accessibility sizes the field goes under its name. It reads the keypad's own separator.

**The value it understood stands under the field from the first digit,** trailing, `.footnote`, `ikincil`, starting with "=", written with `quantity(_:)` so no digit is lost. Its line is always there, empty or not, so nothing jumps. Up to text size xLarge it stands in the lower part of the 44 pt that belong to the field, so that an empty row has no hole at its bottom.

| Typed | Keypad | What stands under the field |
|---|---|---|
| 12345 | any | = 12.345 TL |
| 1250,5 | "," | = 1.250,5 TL |
| 12.345 | "." | = 12,345 |
| 1.234 (pasted) | "," | İki türlü okunabiliyor: 1,234 ya da 1.234. Binlik ayırmadan yaz. |

A field of money ends in TL or USD, a quantity in nothing. A message takes the place of the understood value and is red only after "Kaydet"; while typing it is `ikincil`. VoiceOver reads the field as "Tutar, 1250,5, okunan 1.250,5 lira".

| What is wrong | Message |
|---|---|
| Empty | Bir sayı yaz. A name: Bir ad yaz. |
| Not a number | Bu, sayı olarak okunamadı. Silip yeniden yaz, 12345 gibi. |
| Zero where an amount is needed | Sıfırdan büyük bir sayı yaz. |
| 18 digits or more | Daha küçük bir sayı yaz. |
| A date more than a year ahead. The calendar doesn't offer one; only a phone whose clock goes back while the form is open gets here | En fazla bir yıl sonrasını seçebilirsin. |

**Needed:** the name, and above zero the amount of a record, an asset's quantity and price, a purchase's quantity and price, an instalment and its count, a goal's price. Everything else may stay empty.

## Yeni kayıt
Opens at `.large` with the keypad up. On the small iPhone everything down to the chips is above the keypad.

1. **Kind:** segmented, Gider · Gelir · Yatırım · Diğer. Starts at Gider.
2. **Amount:** centred, 56 pt bold through `@ScaledMetric(relativeTo: .largeTitle)`, tabular, "TL" after it at half the size, prompt "0". One line, shrinks to half. Under it the understood value, centred.
3. **Chips:** the first six of MoneyCore's list for this kind (the most used first; for Gider "Diğer" is always the third), wrapping over up to three rows, then "Tüm kategoriler". Sample: Elektrik · Kira · Diğer · Kredi kartı ödemesi · Market · Ulaşım ve araç · Tüm kategoriler. 44 pt tall, capsule, `.body`. Not chosen: primary text on `tertiarySystemFill`. Chosen: `golUstu` on `gol` with a leading `checkmark`.
4. **Tarih:** compact `DatePicker`, today; from another month in Aylar, that month's first day, or today when that is more than a year ahead.
5. **Açıklama:** one line, prompt "İsteğe bağlı".

**Taps after the digits:** chip, Kaydet: 2. Another kind: 3. From the full list: "Tüm kategoriler", the category, Kaydet: 3. A kind with only one built-in category (Yatırım satışı, Devir) has it chosen already.
**More than three:** another kind and the full list, 4. Diğer with another type than Transfer, 4. Another kind at the largest text, where the menu is a tap of its own, 4.

- **"Tüm kategoriler"** pushes a list: "Yeni kategori" on top, a text field with a plus and its prompt in `gol`, so that it looks like a way to add one (no plus in large text), then your own words, then the built-in ones, with search. Choosing one goes back, and it is then the first chip, chosen.
- **Diğer** (kind) adds a menu `Picker` "Hareket türü": Transfer, Yatırım satışı, Devir; footer "Bunlar gelir, gider ve yatırım toplamlarına katılmaz." Once money in hand is counted, a second sentence says what the chosen type does to it: "Transfer, eldeki paranı değiştirmez.", "Satış, eldeki parana eklenir. Sattığın varlığı Yatırım sekmesinde azalt ya da sil." or "Eldeki para kendiliğinden devreder; bunun için devir kaydı gerekmez."
- **Yatırım** (kind) has a footer under the chips: "Bu tutar eldeki parandan çıkar. Varlığın kendisi Yatırım sekmesinde eklenir." (only the second sentence while money in hand isn't counted). The record is only the money that moved. After "Kaydet" [the bar](states.md#undo) offers to add the asset, also when an older record has just become one of this kind.
- Each kind remembers its own chosen category while the form is open.
- Every refused "Kaydet" brings the wrong field back into view, not only the first.
- No category on "Kaydet": "Bir kategori seç." under the chips.
- A saved record closes the sheet and nothing else: no haptic, no drop. The one haptic that celebrates belongs to the drop on [Hedef](hedef.md).
- **Largest text:** the kind is a menu `Picker` without its name; chips are full-width rows, the most used first and "Diğer" second, so they are the first ones seen; on iPhone 17e both are above the keypad, on the SE the first one. For that the digits stop at 75 pt, and the line for the understood value takes no room until there is one. A swipe puts the keypad away; then the rest.
- "Kayıt" is the same form with the values filled in and the keypad down.

## Varlık
"Yeni varlık" / "Varlık". Tür (menu) · Ad veya kod · Para birimi (TL, Dolar) · Adet · Ortalama maliyet · Güncel birim fiyat · Alınan temettü · for a dollar asset **Alış kuru (TL)** · "Hedef hesabına ait" (toggle; already on when opened from Hedef). Nakit has only Ad, Para birimi, Tutar and the toggle, and the footer "Maaş hesabını ekleme: oradaki para, Özet'teki Eldeki para içinde zaten sayılır."

- **Less in "Birikim"** ([FR-CSH-006](../../srs/SRS.md#fr-csh-006)): under the amount a toggle appears, already on: "Aradaki 2.000 TL eldeki parana eklensin". Only for the asset that "Para ekle" fills, and only when the amount gets smaller.
- **Footer of the numbers:** "Ortalama maliyet, bir adet için ödediğin ortalama tutardır. Temettü, bugüne kadar aldıklarının toplamıdır." The dividend is asked for Kripto too, because an old record may hold one.
- Alış kuru, footer: "Alış günündeki dolar kuru. Bilmiyorsan boş bırak: kâr yalnızca dolar olarak gösterilir." It may stay empty, and never holds today's rate as a suggestion.
- An old dollar asset opens with it empty and "kur bilgisi yok" as the prompt.
- An asset with several purchases shows "3 alım" and its averages. Making only the quantity smaller keeps the purchases. Any other change to quantity, cost, currency or rate makes them one, and the footer then says "Alımlar tek alım olarak birleşir."

## Alım ekle
Title "Alım ekle", the asset's name as the section's header. Alınan adet · Alış fiyatı (TL or USD) · Tarih · for a dollar asset Alış kuru (TL). Above the footer, once both numbers are there: "Yeni ort. maliyet" **101,60 TL** (sample: Örnek Hisse A, 400 at 95, plus 100 at 128). Footer: "Eldeki parandan düşmesi ve aylık yatırım toplamına girmesi için Aylar'da ayrıca kayıt ekle."; while money in hand isn't counted, "Aylık yatırım toplamına eklemek için Aylar'da ayrıca kayıt ekle."

<a id="prices"></a>
## Fiyatlar
"Dolar kuru (TL)" 40, then "Birim fiyatlar": one field per asset except cash, name and currency as its label ("Örnek Coin (USD)" 7,5), the day of the last change under it ("29 Aralık 2026"), and on the same line, under the digits, the value as it was read. Only a price that changed gets today's date. The form adds no price by itself and says so: "Fiyatları sen yazarsın; uygulama internete bağlanmaz."

## Borç
"Yeni borç" / "Borç". Tür (Kredi kartı, Kredi, Diğer) · Ad · Aylık taksit (TL) · Toplam taksit sayısı · İlk ödeme tarihi. Once filled, one row: "4 / 9 ödendi" and "Kalan 12.000 TL". Footer: "Tarihi gelen taksitler ödenmiş sayılır." Not a whole number from 1 to 600: "1 ile 600 arasında bir tam sayı yaz."

## Hedef
"Hedef": Hedefin adı · Fiyatı (TL) · Elindeki katkı (TL) · Aylık birikim (TL). Footer: "Katkı, örneğin satacağın aracın değeridir ve net varlığına eklenmez. Katkı ve aylık birikim isteğe bağlıdır." A further goal has the same fields, with "Biriken (TL)" instead of "Elindeki katkı (TL)" and the footer "Aylık birikim isteğe bağlıdır."

The main goal's last row is "Hedefi kaldır", red: it saves an empty goal, the assets in its account stay, and the [undo bar](states.md#undo) brings it back.

## Varlık hedefi
One field, "Hedef (TL)" 100.000. Footer: "Her hisse, altın, fon ve döviz bu tutara göre ölçülür. Kapatmak için boş bırak."

<a id="eldeki-para"></a>
## Eldeki para
Opened from [Özet](ozet.md#eldeki-para). "Şu an elinde ne kadar var?" (`.headline`) over the amount field of Yeni kayıt, empty, keypad up. Under it "Şimdi görünen" **15.000 TL**, so that the two can be compared; it isn't in the field, because whoever comes here wants to write another one. Footer: "Cüzdanındaki ve banka hesabındaki paranın toplamını yaz. Sonrası kayıtlarınla kendiliğinden değişir." and, when there is a cash asset, "Nakit varlık olarak eklediklerini katma, onlar ayrıca sayılır." Zero is an answer; an empty field isn't. The answer itself isn't stored: it moves the opening amount ([ADR-0019](../../architecture/adr/0019-money-in-hand.md)).

## Not here
No calculator, no camera, no currency symbol, no suggestion of an amount or a price, no progress dots, no praise after saving.

## Texts

| Türkçe |
|---|
| Yazdıkların silinsin mi? |
| Yazmaya devam et |
| Kaydedilmedi |
| = %@ |
| okunan %@ |
| İki türlü okunabiliyor: %@ ya da %@. Binleri ayırmadan yaz, 12345 gibi. |
| Bir ad yaz. |
| Bir sayı yaz. |
| Bu, sayı olarak okunamadı. Silip yeniden yaz, 12345 gibi. |
| Sıfırdan büyük bir sayı yaz. |
| Daha küçük bir sayı yaz. |
| Yeni kayıt |
| Kayıt |
| Tür |
| Tutar |
| Kategori |
| Tüm kategoriler |
| Ara |
| Böyle bir kategori yok |
| Önceki |
| Sonraki |
| “%@” kategorisini ekle |
| Yeni kategori |
| Bir kategori seç. |
| Açıklama |
| İsteğe bağlı |
| Hareket türü |
| Bunlar gelir, gider ve yatırım toplamlarına katılmaz. |
| Yeni varlık |
| Varlık |
| Ad veya kod |
| Para birimi |
| Ortalama maliyet |
| Ortalama maliyet, bir adet için ödediğin ortalama tutardır. Temettü, bugüne kadar aldıklarının toplamıdır. |
| Varlığın kendisi Yatırım sekmesinde eklenir. |
| Güncel birim fiyat |
| Alış kuru (TL) |
| Alış günündeki dolar kuru. Bilmiyorsan boş bırak: kâr yalnızca dolar olarak gösterilir. |
| Hedef hesabına ait |
| %lld alım |
| Alımlar tek alım olarak birleşir. |
| Alınan adet |
| Alış fiyatı (TL) |
| Alış fiyatı (USD) |
| Yeni ort. maliyet |
| Aylık yatırım toplamına eklemek için Aylar'da ayrıca kayıt ekle. |
| Eldeki parandan düşmesi ve aylık yatırım toplamına girmesi için Aylar'da ayrıca kayıt ekle. |
| Bu tutar eldeki parandan çıkar. Varlığın kendisi Yatırım sekmesinde eklenir. |
| Transfer, eldeki paranı değiştirmez. |
| Satış, eldeki parana eklenir. Sattığın varlığı Yatırım sekmesinde azalt ya da sil. |
| Eldeki para kendiliğinden devreder; bunun için devir kaydı gerekmez. |
| Aradaki %@ eldeki parana eklensin |
| Maaş hesabını ekleme: oradaki para, Özet'teki Eldeki para içinde zaten sayılır. |
| Şu an elinde ne kadar var? |
| Şimdi görünen |
| Cüzdanındaki ve banka hesabındaki paranın toplamını yaz. Sonrası kayıtlarınla kendiliğinden değişir. |
| Nakit varlık olarak eklediklerini katma, onlar ayrıca sayılır. |
| Dolar kuru (TL) |
| Birim fiyatlar |
| Fiyatları sen yazarsın; uygulama internete bağlanmaz. |
| Yeni borç |
| Borç |
| Ad |
| Aylık taksit (TL) |
| Toplam taksit sayısı |
| İlk ödeme tarihi |
| Kalan %@ |
| Tarihi gelen taksitler ödenmiş sayılır. |
| 1 ile 600 arasında bir tam sayı yaz. |
| En fazla bir yıl sonrasını seçebilirsin. |
| Hedef |
| Hedefin adı |
| Fiyatı (TL) |
| Elindeki katkı (TL) |
| Aylık birikim (TL) |
| Biriken (TL) |
| Katkı, örneğin satacağın aracın değeridir ve net varlığına eklenmez. Katkı ve aylık birikim isteğe bağlıdır. |
| Aylık birikim isteğe bağlıdır. |
| Hedefi kaldır |
| Hedef (TL) |
| Her hisse, altın, fon ve döviz bu tutara göre ölçülür. Kapatmak için boş bırak. |

## Backlinks
<!-- backlinks:start -->
- [Design, the rules every screen shares](../README.md)
- [Hedef, the goal lake](hedef.md)
- [Özet, the summary](ozet.md)
- [Settings, backup, restore and the lock](settings-restore-lock.md)
- [Yatırım, the investments](yatirim.md)
- [Colours, the contrast check, shared parts and the screen briefs](../../implementations/2026-12-30-design-foundations.md)
- [Forms, settings, restore, the lock and the states](../../implementations/2026-12-30-forms-settings-lock.md)
- [New records end a year ahead, old ones keep their date](../../implementations/2027-01-01-date-limit.md)
- [Income reaches net worth through "Eldeki para"](../../implementations/2027-01-01-eldeki-para.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
