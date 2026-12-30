---
id: SCREEN-OZET
title: Özet, the summary
status: draft
date: 2026-12-30
owner: Mert Efe Şensoy
related: [DESIGN-RULES, SRS]
---

# Özet

[Shared rules](../README.md) · [FR-LAK-002](../../srs/SRS.md#fr-lak-002) · [FR-SUM-001](../../srs/SRS.md#fr-sum-001) to [003](../../srs/SRS.md#fr-sum-003) · [FR-AST-003](../../srs/SRS.md#fr-ast-003)

**What the person wants:** what do I own once my instalments are paid, and what did this month leave me.

Large title "Özet", "Ayarlar" leading, "Kayıt ekle" trailing. An inset grouped `List`, in this order:

## 1. The lake card (first section, zero insets)

At least 220 pt tall, the width of the section. **Its full height is everything owned: water is net worth, sky is debt.** Sample: 214.400 of 284.500 is 75,4% water.

| | What | How |
|---|---|---|
| Top | Kalan borç **70.100 TL** | One row, `.subheadline`, amount semibold, 16 pt from the top |
| Bottom | Net varlık | `.subheadline` |
| | **214.400 TL** | `.figure` |
| | Varlıklarının toplamı 284.500 TL | `.footnote`, 16 pt from the bottom |

- The scene, the two inks and the white copy work as in [Hedef](hedef.md#the-text-and-the-water), with the same `Lake`. 0% is the card's bottom edge, 100% its top edge. No dotted line, no button, and a tap does nothing.
- When a figure changes, the level moves in 400 ms without a bounce. Never a drop: [only the goal plays it](hedef.md#where-the-drop-falls).
- **Largest text:** the card grows with its text and the water stays the same share of it. The top row becomes a column.

| State | The card |
|---|---|
| No debt | Full. The top row says "Borç yok" |
| Debt larger than assets | Empty: all sky. Net varlık **-12.300 TL**, and the last line says "Borcun, varlıklarından 12.300 TL fazla." |
| Debt, nothing owned | The same |
| Dollar assets, no rate today | "Net varlık, eksik". The next section says why |
| Nothing owned, nothing owed, but records exist | No card. The list starts with this month |

## 2. What is missing (only when something is)
"Dolarla tuttuğun %lld varlık sayılmadı: dolar kuru yazılmamış." with symbol `exclamationmark.circle` in `ikincil`, and the button "Dolar kurunu yaz", which opens [the price form](forms.md#prices). The number counts the assets whose `missingRate` is `.today`, wherever they are kept.

## 3. "Nelerden oluşuyor?"
`AmountRow`s in the demo's order, empty groups left out: Hisse 97.200 TL · Altın 47.200 TL · Fon 43.800 TL · Döviz · Kripto 36.000 TL · Nakit 15.000 TL · Diğer · Örnek araç hesabı 45.300 TL · **Kalan borç -70.100 TL**, the only one in red. They add up to net worth. Without a goal name the account is "Hedef hesabı".

## 4. "Aralık 2026"
1. `GaugeRow`: bowl at 36,6%, Tasarruf oranı **%36,6**
2. ● Gelir 84.500 TL (dot `gelir`)
3. ● Gider 53.560 TL (dot `gider`)
4. ● Yatırım 15.600 TL (dot `yatirim`)

No income: no bowl, "Tasarruf oranı" with "Gelir yazılmamış". Spent more than earned: an empty bowl and the real number, "-%12,0". No records this month: one row, "Bu ayda kayıt yok."

## 5. "Son 12 ay (TL)"
Swift Charts, grouped `BarMark`s, always in the order Gelir, Gider, Yatırım, so the place says it as well as the colour. Legend above, leading. Height 210 pt, every second month named; at accessibility sizes 280, with one line under it, "Ocak 2026 – Aralık 2026", because names under the bars would print over each other. The axis is short, `compact(_:)`: "80b" in Turkish, "80K" in English; from a million "1,2 mn", "1.2M".
`chartXSelection` on a month writes under the chart: "**Kasım 2026**", then "Gelir 84.736 TL, Gider 55.808 TL, Yatırım 10.240 TL". Before that: "Bir aya dokun, tutarlarını gör."
Chart's label: "Son 12 ayın geliri, gideri ve yatırımı". Fewer than 12 months: the empty ones stay, at zero.

## 6. "Yıllık karşılaştırma"
A `Grid`: names leading, years as trailing columns with `.headline`.

| | 2025 | 2026 |
|---|---:|---:|
| Tasarruf oranı | %33,9 | %31,1 |
| Aylık ort. gelir | 69.746 TL | 79.838 TL |
| Aylık ort. gider | 46.084 TL | 54.987 TL |
| Aylık ort. yatırım | 10.300 TL | 11.133 TL |

One year only: the header is "2026 yılı" and there is one column. A year without income has no rate: "Gelir yazılmamış". Footer: "Ortalamalar, kayıt girdiğin ay sayısına bölünür." At accessibility sizes each line is a name with "2025: 69.746 TL" and "2026: 79.838 TL" under it. No arrows, no colour for better or worse.

## Empty ledger
No card. Section "Buradan başla": "İlk kaydı ekle", "Varlık ekle", "Borç ekle", footer "Net varlığın, tasarruf oranın ve kalan borcun yazdıklarından hesaplanır." Then "Örnek verilerle gez", footer "Örnek veriler uydurmadır ve kaydedilmez."

## VoiceOver
The card is one element: "Net varlık, 214.400 lira. Kalan borç, 70.100 lira. Varlıklarının toplamı 284.500 lira. Su %75,4." Empty: "Net varlık, -12.300 lira. Borcun, varlıklarından 12.300 lira fazla." Then the sections in order. The bowl is hidden; its row reads "Tasarruf oranı, %36,6".

## Not here
No portfolio return (Yatırım), no month result (Aylar), no goal percentage (Hedef), no limits, no advice, no comparison words such as "better" or "less than last year".

## Texts

| Türkçe | English |
|---|---|
| Net varlık | Net worth |
| Net varlık, eksik | Net worth, partial |
| Varlıklarının toplamı %@ | You own %@ in all |
| Borç yok | No debt |
| Borcun, varlıklarından %@ fazla. | You owe %@ more than you own. |
| Su %@ | Water at %@ |
| Nelerden oluşuyor? | What it is made of |
| %@ hesabı | %@ account |
| Son 12 ay (TL) | Last 12 months (TL) |
| Son 12 ayın geliri, gideri ve yatırımı | Income, spending and investing over the last 12 months |
| Bir aya dokun, tutarlarını gör. | Tap a month to see its amounts. |
| Gelir %@, Gider %@, Yatırım %@ | Income %@, Spending %@, Investing %@ |
| Yıllık karşılaştırma | Year by year |
| %@ yılı | %@ |
| Aylık ort. gelir | Monthly avg. income |
| Aylık ort. gider | Monthly avg. spending |
| Aylık ort. yatırım | Monthly avg. investing |
| Ortalamalar, kayıt girdiğin ay sayısına bölünür. | Averages are divided by the number of months with records. |
| Buradan başla | Start here |
| İlk kaydı ekle | Add your first record |
| Net varlığın, tasarruf oranın ve kalan borcun yazdıklarından hesaplanır. | Your net worth, savings rate and remaining debt are worked out from what you enter. |

## Backlinks
<!-- backlinks:start -->
- [Design, the rules every screen shares](../README.md)
- [Aylar, the months](aylar.md)
- [Settings, backup, restore and the lock](settings-restore-lock.md)
- [Empty, sample, problems and undo](states.md)
- [Yatırım, the investments](yatirim.md)
- [Colours, the contrast check, shared parts and the screen briefs](../../implementations/2026-12-30-design-foundations.md)
- [Özet, Aylar, Yatırım and Borç](../../implementations/2026-12-30-list-screens.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
