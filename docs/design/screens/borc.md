---
id: SCREEN-BORC
title: Borç, instalments and loans
status: draft
date: 2026-12-30
owner: Mert Efe Şensoy
related: [DESIGN-RULES, SRS]
---

# Borç

[Shared rules](../README.md) · [FR-DBT-001](../../srs/SRS.md#fr-dbt-001) · [FR-DBT-002](../../srs/SRS.md#fr-dbt-002) · [FR-LAK-003](../../srs/SRS.md#fr-lak-003)

**What the person wants:** how much is left, how far along is each one, and what the card will take next month.

Large title "Borç", "Ayarlar" leading, "Borç ekle" trailing. A native list, no lake.

1. **`FigureHeader`:** Kalan borç, **70.100 TL**, "Kalan taksitlerin toplamı". Primary colour, not red.
2. **"Kredi kartı taksitleri":** Kalan toplam **19.400,00 TL** · Ocak 2027 ödemesi **4.250,00 TL**, then a plan per row.
3. **"Karta düşecek taksitler",** the screen's one chart: an `AmountRow` per month with a `CompareBar` in `gider` under it.
   Ocak 2027 4.250,00 TL · Şubat 4.250,00 TL · Mart 4.250,00 TL · Nisan 4.250,00 TL · Mayıs 2.400,00 TL. The year stands beside the first month and beside every January.
   Footer: "Bu taksitleri ayrıca gider olarak girme; kredi kartı ödemesinin içindedir."
4. **"Krediler ve diğer borçlar":** plans that aren't on a card.
5. **"Bitenler":** plans fully paid, full bowls, "Bitti".

## A plan
A `GaugeRow`: a bowl, the plan's name, a note, and what is left. Largest remaining amount first.

| Bowl | Name | Note | Left |
|---|---|---|---:|
| 4/9 | Telefon taksiti | 4 / 9 ödendi, ayda 2.400,00 TL | 12.000,00 TL |
| 2/6 | Beyaz eşya | 2 / 6 ödendi, ayda 1.850,00 TL | 7.400,00 TL |
| 11/24 | İhtiyaç kredisi | 11 / 24 ödendi, ayda 3.900,00 TL | 50.700,00 TL |

- The level is paid instalments over all instalments: 44,4%, 33,3%, 45,8%. **Full means paid off.**
- It is a `DisclosureGroup`. Open: Kalan taksit 5 · Sonraki ödeme 10 Ocak 2027 · Son ödeme Mayıs 2027 · "Düzenle". Son ödeme for the others: Nisan 2027, Ocak 2028.
- An instalment due today is already counted as paid; the level changes with the day and never with a drop.
- A swipe deletes with [undo](states.md#undo).

## Empty
`ContentUnavailableView`: symbol `creditcard`, "Borç yok", "Kart taksitlerini ve kredilerini ekle. Taksitler, tarihi geldikçe ödenmiş sayılır.", `FilledButton` "Borç ekle". Everything paid: the header says 0 TL and "Bitenler" stays.

## Largest text
Bowl on top (it grows to at most 88 pt), then name, note, amount in one column. Bars keep the full width.

## VoiceOver
"Telefon taksiti, 4 / 9 ödendi, ayda 2.400,00 lira, 12.000,00 lira" (`spokenNote`). The bowl is hidden, because the row says its number. A month: "Ocak 2027, 4.250,00 lira".

## Not here
No interest or early payment sums (the app doesn't know the rate), no red total, no "you're nearly there", no "pay" button, no countdown.

## Texts

| Türkçe | English |
|---|---|
| Kalan taksitlerin toplamı | The instalments still to pay |
| Kredi kartı taksitleri | Card instalments |
| Kalan toplam | Total left |
| %@ ödemesi | %@ payment |
| Karta düşecek taksitler | Instalments coming to the card |
| Bu taksitleri ayrıca gider olarak girme; kredi kartı ödemesinin içindedir. | Don't enter these as spending too: they are part of the credit card payment. |
| Krediler ve diğer borçlar | Loans and other debts |
| Bitenler | Paid off |
| %lld / %lld ödendi, ayda %@ | %lld of %lld paid, %@ a month |
| Kalan taksit | Instalments left |
| Sonraki ödeme | Next payment |
| Son ödeme | Last payment |
| Kart taksitlerini ve kredilerini ekle. Taksitler, tarihi geldikçe ödenmiş sayılır. | Add your card instalments and loans. Each instalment counts as paid once its date comes. |

"Bitti" on a finished plan is the shared key "Bitti", which is "Done" in English too.

## Backlinks
<!-- backlinks:start -->
- [Design, the rules every screen shares](../README.md)
- [Empty, sample, problems and undo](states.md)
- [Colours, the contrast check, shared parts and the screen briefs](../../implementations/2026-12-30-design-foundations.md)
- [Özet, Aylar, Yatırım and Borç](../../implementations/2026-12-30-list-screens.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
