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

At least 220 pt tall, the width of the section. **Its full height is everything owned, money in hand included: water is net worth, sky is what is missing.** That is debt and, when it is below zero, money in hand. Sample: 214.400 of 284.500 is 75,4% water.

| | What | How |
|---|---|---|
| Top | Kalan borç **70.100 TL** | One row, `.subheadline`, amount semibold, 16 pt from the top |
| Bottom | Net varlık | `.subheadline` |
| | **214.400 TL** | `.figure` |
| | Sahip olduklarının toplamı 284.500 TL | `.footnote`, 16 pt from the bottom |

- The scene, the two inks and the white copy work as in [Hedef](hedef.md#the-text-and-the-water), with the same `Lake`. 0% is the card's bottom edge, 100% its top edge. No dotted line; a tap does nothing except on the small [copy button](states.md#copying). Behind the water stands the far bank and under it lie two depths ([DESIGN.md](../../../DESIGN.md#the-lake-a-scene-used-twice)).
- When a figure changes, the level moves in 400 ms without a bounce. Never a drop: [only the goal plays it](hedef.md#where-the-drop-falls).
- **Largest text:** the top row becomes a column. The card grows until the surface runs through neither text, because a debt with a line through it looks crossed out; the water stays the same share of the card.

| State | The card |
|---|---|
| No debt | Full. The top row says "Borç yok" |
| Debt larger than assets | Empty: all sky. Net varlık **-12.300 TL**, and the last line says "Borcun, sahip olduklarından 12.300 TL fazla." |
| Debt, nothing owned | The same |
| Money in hand below zero | The sky has a line more, "Eldeki para **-12.400 TL**", above the debt. The height is what is owned without it, so the water is still net worth. The last line always says "Sahip olduklarının toplamı", because "Borcun fazla" would name the wrong reason |
| Dollar assets, no rate today | "Net varlık, eksik". The next section says why |
| Everything is exactly 0 TL, but records exist | Empty, with **0 TL**, as the widget says it. Only while money in hand isn't counted there is no card, and the list starts with this month |

## 2. What is missing (only when something is)
"Dolarla tuttuğun %lld varlık sayılmadı: dolar kuru yazılmamış." with symbol `exclamationmark.circle` in `ikincil`, and the button "Dolar kurunu yaz", which opens [the price form](forms.md#prices). The number counts the assets whose `missingRate` is `.today`, wherever they are kept.

<a id="eldeki-para"></a>
## 2b. "Eldeki para" (only for records from before there was one)
Shown while the ledger has no opening amount ([FR-CSH-003](../../srs/SRS.md#fr-csh-003)), right under the card. Two rows: "Elindeki tutarı yaz" opens [the question](forms.md#eldeki-para); "Kayıtlarından hesapla" has the amount it would lead to at its end and chooses it. Footer: "Net varlığın şimdilik yalnızca varlıklarını ve borçlarını sayar. Birini seçene kadar hiçbir tutar değişmez.", "Kayıtlarından hesaplarsan, ilk kaydından önce elinde para olmadığı varsayılır.", once money was put aside for the goal "Hedefe ayırdığın 5.000 TL bu tutardan düşüldü." and, when there is a cash asset outside the goal account, "Maaş hesabını Nakit varlık olarak eklediysen, kayıtlarından hesaplamadan önce onu sil; yoksa iki kez sayılır." Nothing else on the page changes until then.

## 3. "Nelerden oluşuyor?"
First **Eldeki para 15.000 TL**, with the pocket symbol and its name in `gol`, because a tap opens [the question](forms.md#eldeki-para). Always there once it is counted, also at 0. Below zero the amount is in `kotu` with its sign, and under it stand "Elinde olandan fazlası çıkmış görünüyor. Başlangıçtaki paranı ya da bir gelirini yazmamış olabilirsin." and the button "Elindeki tutarı yaz".

Then `AmountRow`s in the demo's order, empty groups left out: Hisse 97.200 TL · Altın 47.200 TL · Fon 43.800 TL · Döviz · Kripto 36.000 TL · Nakit · Diğer · Örnek araç hesabı 45.300 TL · **Kalan borç -70.100 TL**, the only one in red. They add up to net worth. Without a goal name the account is "Hedef hesabı".

## 4. "Aralık 2026"
1. `GaugeRow`: bowl at 36,6%, Tasarruf oranı **%36,6**
2. ● Gelir 84.500 TL (dot `gelir`)
3. ● Gider 53.560 TL (dot `gider`)
4. ● Yatırım 15.600 TL (dot `yatirim`)

Footer: the sentence about the rate from [Aylar](aylar.md).

No income: no bowl, "Tasarruf oranı" with "Gelir yazılmamış". Spent more than earned: an empty bowl and the real number, "-%12,0". No records this month: one row, "Bu ayda kayıt yok."

## 5. "Son 12 ay (TL)"
Swift Charts, grouped `BarMark`s, always in the order Gelir, Gider, Yatırım, so the place says it as well as the colour. Legend above, leading. Height 210 pt, every second month named; at accessibility sizes 280, with one line under it, "Ocak 2026 – Aralık 2026", because names under the bars would print over each other. The legend's dots grow with the text. The axis is short: "80 bin"; from a million "1,2 mn".
`chartXSelection` on a month writes under the chart: "**Kasım 2026**", then "Gelir 84.736 TL, Gider 55.808 TL, Yatırım 10.240 TL". Before that: "Bir aya dokun, tutarlarını gör." The place under the chart keeps the height of its longest month, so nothing moves at a tap; at accessibility sizes it keeps none, because that was half an empty screen.
Chart's label: "Son 12 ayın geliri, gideri ve yatırımı". Fewer than 12 months: the empty ones stay, at zero.

## 6. "Yıllık karşılaştırma"
A `Grid`: names leading, years as trailing columns with `.headline`.

| | 2025 | 2026 |
|---|---:|---:|
| Tasarruf oranı | %33,9 | %31,1 |
| Aylık ort. gelir | 69.746 TL | 79.838 TL |
| Aylık ort. gider | 46.084 TL | 54.987 TL |
| Aylık ort. yatırım | 10.300 TL | 11.133 TL |

One year only: the header is "2026 yılı" and there is one column. A year without income has no rate: "Gelir yazılmamış". Footer: "Ortalamalar, kayıt girdiğin ay sayısına bölünür." From xLarge on each line is a name with "2025: 69.746 TL" and "2026: 79.838 TL" under it. No arrows, no colour for better or worse.

## Empty ledger
No card. The house on the shore, then the section "Buradan başla": "İlk kaydı ekle", "Varlık ekle", "Borç ekle", footer "Net varlığın, tasarruf oranın ve kalan borcun yazdıklarından hesaplanır." and under it "Yazdıkların evde kalır: uygulama internete bağlanmaz, hesap istemez." That is the only place in the app that uses the second meaning of the name, and it holds only while there is no network and no account. Then "Örnek verilerle gez", footer "Örnek veriler uydurmadır ve kaydedilmez."

## VoiceOver
The card's texts are one element, and its button is another, "Kopyala, Net varlık", so that Voice Control can tap it. The texts: "Net varlık, 214.400 lira. Kalan borç, 70.100 lira. Sahip olduklarının toplamı 284.500 lira. Su seviyesi %75,4." Empty: "Net varlık, -12.300 lira. Borcun, varlıklarından 12.300 lira fazla." Then the sections in order. The bowl is hidden; its row reads "Tasarruf oranı, %36,6".

## Not here
No portfolio return (Yatırım), no month result (Aylar), no goal percentage (Hedef), no limits, no advice, no comparison words such as "better" or "less than last year".

## Texts

| Türkçe |
|---|
| Net varlık |
| Net varlık, eksik |
| Sahip olduklarının toplamı %@ |
| Borç yok |
| Eldeki para |
| Elindeki tutarı yaz |
| Kayıtlarından hesapla |
| Net varlığın şimdilik yalnızca varlıklarını ve borçlarını sayar. Birini seçene kadar hiçbir tutar değişmez. |
| Kayıtlarından hesaplarsan, ilk kaydından önce elinde para olmadığı varsayılır. |
| Hedefe ayırdığın %@ bu tutardan düşüldü. |
| Maaş hesabını Nakit varlık olarak eklediysen, kayıtlarından hesaplamadan önce onu sil; yoksa iki kez sayılır. |
| Elinde olandan fazlası çıkmış görünüyor. Başlangıçtaki paranı ya da bir gelirini yazmamış olabilirsin. |
| Borcun, sahip olduklarından %@ fazla. |
| Su seviyesi %@ |
| Nelerden oluşuyor? |
| %@ hesabı |
| Son 12 ay (TL) |
| Son 12 ayın geliri, gideri ve yatırımı |
| Bir aya dokun, tutarlarını gör. |
| %@ bin |
| Gelir %@, gider %@, yatırım %@ |
| Yıllık karşılaştırma |
| %@ yılı |
| Aylık ort. gelir |
| Aylık ort. gider |
| Aylık ort. yatırım |
| Ortalamalar, kayıt girdiğin ay sayısına bölünür. |
| Buradan başla |
| İlk kaydı ekle |
| Net varlığın, tasarruf oranın ve kalan borcun yazdıklarından hesaplanır. |
| Yazdıkların evde kalır: uygulama internete bağlanmaz, hesap istemez. |

## Backlinks
<!-- backlinks:start -->
- [Design, the rules every screen shares](../README.md)
- [Aylar, the months](aylar.md)
- [Forms, new record to goal](forms.md)
- [Settings, backup, restore and the lock](settings-restore-lock.md)
- [Empty, sample, problems and undo](states.md)
- [Yatırım, the investments](yatirim.md)
- [Colours, the contrast check, shared parts and the screen briefs](../../implementations/2026-12-30-design-foundations.md)
- [Özet, Aylar, Yatırım and Borç](../../implementations/2026-12-30-list-screens.md)
- [Fixes after the design review and the attack with extreme data](../../implementations/2026-12-30-review-fixes.md)
- [Income reaches net worth through "Eldeki para"](../../implementations/2027-01-01-eldeki-para.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
