---
id: SCREEN-HEDEF
title: Hedef, the goal lake
status: draft
date: 2026-12-30
owner: Mert Efe Şensoy
related: [DESIGN-RULES, SRS]
---

# Hedef

[Shared rules](../README.md) · [FR-LAK-001](../../srs/SRS.md#fr-lak-001) · [FR-LAK-004](../../srs/SRS.md#fr-lak-004) · [FR-GOL-001](../../srs/SRS.md#fr-gol-001) to [004](../../srs/SRS.md#fr-gol-004)

**What the person wants:** how far am I, when will I get there, and let me put some in.

## The lake, top to bottom (iPhone 17e, sample)

| | What | How |
|---|---|---|
| Bar | Title "Örnek araç" (the goal's name), inline. "Ayarlar" leading, "Ayrıntılar" trailing | System bar on `sig` |
| Line | **900.000 TL**, above a dotted line across the whole width | `.subheadline`, semibold. The line is 2 pt, `derin`, dash 2, gap 6, round caps |
| Sky | **%43,9** | Bold, 72 pt through `@ScaledMetric(relativeTo: .largeTitle)`, one line, may shrink to half |
| | 2030 Temmuz'da olur | `.title3`, semibold |
| | 3 yıl 7 ay, ayda 12.000 TL | `.subheadline` |
| Water | Biriken **395.300 TL** · Kalan **504.700 TL** | Two equal columns: name `.subheadline`, amount `.figureSmall` |
| | Para ekle | The lake button, full width, 50 pt |

Texts start 20 pt from the left. The sky block hangs 24 pt under the line; the water block stands 16 pt above the bottom.

### The scale
- **0 is the top edge of the tab bar, 100% is the dotted line,** and the water's height is exactly its share of that distance. No smallest height, no rounding.
- The far bank and two depths lie around the water ([DESIGN.md](../../../DESIGN.md)), during the moment too. They follow the surface and say nothing.
- Under the tab bar the scene goes on in the colour of its lowest point. Above the line there is only sky.
- **The selected tab's label** has its neighbours' colour. On iOS 26 the glass turns dark over the water, so the label is white there (7.1:1, black had 2.6:1); in large text the lake scrolls under the bar, the glass stays light and the label black, as on iOS 27 and on the empty page.
- Over 100% the water stops at the line and the number goes on: `%104,2`.

### The text and the water
**Texts never move with the level; they change colour where the water covers them.** Lay the content out once in `derin`. Lay the same content over it in white, clipped to the water's shape (`.mask`), with `allowsHitTesting(false)` and `accessibilityHidden(true)`. Every part of every letter is then 5.4:1 or 9.2:1 at every level and size. The clipping shape includes the rising column, or the column would swallow the text behind it.

**The lake button is drawn once** and reads on both: `.borderedProminent`, capsule, `.tint(.white)`, label `derin`, ring `derin` 2 pt. On the sky the ring shows it, in the water the fill does.

### Largest text
Same content, no second layout. The lake is a `ScrollView` whose content is at least as tall as the screen (`scrollBounceBehavior(.basedOnSize)`); when the text needs more, the lake grows and scrolls with it, and the water stays the same share of it. The two columns become two rows. Behind the scroll view: `sig` above, the bottom's colour below, so a bounce shows no gap.

### Bars, in light and dark
The scene is as bright in dark mode, so white bar text would be 1.7:1. `toolbarBackground(Palette.sig, for: .navigationBar)`, `toolbarBackground(.visible, for: .navigationBar)` and `toolbarColorScheme(.light, for: .navigationBar)`: iOS ignores the scheme unless the background is visible. The bar's buttons are `derin`, from iOS 26 on `.borderedProminent` with a white tint, like "Para ekle": plain glass took the lake's turquoise, and in dark mode a grey. iOS 27 draws them white; on iOS 26 the glass still tints the white, `#B6FFFF` in light and `#E0FFFF` in dark mode (run 52962035795). The tab bar: `toolbarBackground(.visible, for: .tabBar)` before iOS 26. On iOS 26, while the water is under the whole bar, it has a visible background in `enDip` and the dark scheme, because iOS once kept the glass light there. Untouched on iOS 27. While Hedef is selected its label is `.primary` and not `gol` (`AppTab.labelTint`): on iOS 26 it stands on glass over the water, where `gol` was 4.29:1, and 3.82:1 at the largest text. The pill marks the tab. A UI test measures the label in a screenshot; it must reach 4.5:1 in light and dark, at the normal and the largest text. **Look at the status bar in the dark picture.**

## States

| State | What changes |
|---|---|
| No price yet | No number, so no lake: [below](#no-goal-yet) |
| No monthly saving | The date and duration become "Aylık birikim yazılmamış" |
| More than 99 years, or `timeLeft` is nil although something is saved monthly | "99 yıldan uzun sürer", no duration line |
| 100% or more | The date becomes "Göl doldu"; the duration line goes; Kalan is 0 TL; the button stays. Ayrıntılar shows the drawing of a full lake and the same two words where it otherwise asks how long it takes |
| A dollar asset in the goal account, no rate today | "Biriken, eksik" and the partial line under the two columns |
| Sample | The sample line sits between the bar and the goal line, in `derin`: "Örnek veriler" and a "Kapat" button (VoiceOver: "Örneği kapat"), which has a ring at the accessibility sizes, where it stands over the price |

### No goal yet
`ScenePage`, on the normal background: the empty bowl, "Henüz hedef yok", "Fiyatını yaz; ne kadarının tamam olduğunu ve ne kadar süreceğini gör.", `FilledButton` "Hedef belirle". If the goal account or further goals have something in them, show the details list instead, with "Hedef belirle" as its first row.

## Adding money
"Para ekle" opens a sheet as tall as its content (`.height`, scaled with the text; `.large` at accessibility sizes), on an opaque `systemGroupedBackground`, because on iOS 26 a sheet that isn't full height is glass and the lake shows through: title "Para ekle", the amount field of "Yeni kayıt" with the keypad up and the value it understood, "Vazgeç" and "Ekle", black like in every form. A typed amount isn't dropped without the question every form asks ([forms](forms.md)). Footer: "Eldeki parandan hedef hesabına geçer. Net varlığın değişmez."; for a further goal "Bu hedef net varlığına katılmaz, eldeki paran da değişmez." ([FR-GOL-003](../../srs/SRS.md#fr-gol-003)). While money in hand isn't counted: "Hedef hesabına nakit olarak eklenir. Başka bir hesabından aldıysan oradaki tutarı da düşür.", and nothing for a further goal.
When the drop lands, the [undo bar](states.md#undo) offers "**5.000 TL** **eklendi**", "Geri al". Taking it back only lets the water fall: no drop, no sound. For those ten seconds the bar lies over "Para ekle"; scrolling brings the button above it.
It is saved first. Then the sheet closes, and when it is gone the moment starts: the old level and numbers stay until the drop lands at 380 ms.

### Where the drop falls
At 72% of the width, beside the percentage, not over it. The mark's 100 grid is 240 pt here, 2.4 pt a step; with little air above the water it is smaller, so that the bead at its highest isn't cut off: a step is at most the air above the new level ÷ 54.6. Everything that moves is `derin`. Reduce Motion: old and new scene crossfade in 250 ms, with the sound and haptic at its start.

**What plays it: "Para ekle" on the main goal, and on a further goal (in its bowl, 100 grid = the bowl's diameter, or less by the same rule, but at least half of it).** A new record, a purchase or an edit doesn't, even of the kind Yatırım: none of them raises water the person is looking at. The level then moves in 400 ms without a bounce, drop or sound.

**A nearly full bowl still gets its drop.** A bead of less than half the usual size can't be seen, so above about 66% the ring cuts off the top of the mark instead. From about 90% the air is lower than the bead: there it falls across the ring, from the outer edge into the water, in `sig` in light (5.4:1 on the ring) and `su` in dark (3.4:1; `sig` would be 1.5:1). Nothing is drawn outside the ring.

## Ayrıntılar, a pushed list

1. **"Örnek araç"** as header: Fiyatı 900.000 TL · Elindeki katkı 350.000 TL · Hedef hesabı 45.300 TL · Kalan 504.700 TL · "Hedefi düzenle".
2. **"Ne kadar sürer?":** Aylık birikim **12.000 TL**, a `Slider` over `SavingTrial` (100 to 30.000 TL in steps of 100), then **3 yıl 7 ay** in `.figureSmall` and "2030 Temmuz'da olur". Moving it only tries; nothing is saved. Without a saved amount it starts at what would take three years. Footer: "Kaydırarak dene. Getiri hesaba katılmaz; hedefin fiyatıyla birikimin aynı oranda arttığı varsayılır." Hidden at 100%.
3. **"Hedef hesabı":** Kâr / zarar **+3.300 TL**, below it "+%7,9" · Örnek Hisse C in `gol`, "300 × 151,00 TL", 45.300 TL (opens the asset form; a swipe deletes, a long press offers both) · "Varlık ekle". Empty: only the button, footer "Bir varlık eklerken “Hedef hesabına ait”i açarsan burada birikir."
4. **"Diğer hedefler":** a `GaugeRow` each: bowl, "Örnek tatil" in `gol` ("Hedef" without a name), "21.000 / 60.000 TL" and **%35,0**, and with a monthly saving "2028 Ocak'ta olur". A tap edits, a 44 pt `plus.circle` adds money (under the goal from xxLarge on), a swipe deletes with [undo](states.md#undo), a long press offers both. Last row "Hedef ekle".

## VoiceOver
Order: percentage, goal, saved, left, button. "Örnek araç, %43,9, 2030 Temmuz'da olur, 3 yıl 7 ay, ayda 12.000 lira" (one element) · "Hedef, 900.000 lira" · "Biriken, 395.300 lira" · "Kalan, 504.700 lira" · "Para ekle". When the drop lands after 5.000 TL: "%44,5. Biriken 400.300 lira." The slider's value is spoken with the duration: "12.000 lira, 3 yıl 7 ay".

## Not here
No chart, bowl, icon or picture of the goal on the lake, no edit controls, no praise at 100%, no ripples or waves at rest, no percentage in the tab bar.

## Texts

| Türkçe |
|---|
| Ayrıntılar |
| Biriken |
| Biriken, eksik |
| Para ekle |
| %@, ayda %@ |
| Aylık birikim yazılmamış |
| 99 yıldan uzun sürer |
| Göl doldu |
| Henüz hedef yok |
| Fiyatını yaz; ne kadarının tamam olduğunu ve ne kadar süreceğini gör. |
| Hedef belirle |
| Hedefi düzenle |
| Hedef hesabına nakit olarak eklenir. Başka bir hesabından aldıysan oradaki tutarı da düşür. |
| Eldeki parandan hedef hesabına geçer. Net varlığın değişmez. |
| Bu hedef net varlığına katılmaz, eldeki paran da değişmez. |
| Fiyatı |
| Elindeki katkı |
| Hedef hesabı |
| Ne kadar sürer? |
| Aylık birikim |
| Kaydırarak dene. Getiri hesaba katılmaz; hedefin fiyatıyla birikimin aynı oranda arttığı varsayılır. |
| Bir varlık eklerken “Hedef hesabına ait”i açarsan burada birikir. |
| Diğer hedefler |
| Hedef ekle |
| %@ / %@ |
| %@: para ekle |
| %@. Biriken %@. |
| %@ olur |

The month comes from `Month.whenText`, the duration from `MonthSpan.text`.

## Backlinks
<!-- backlinks:start -->
- [Design, the rules every screen shares](../README.md)
- [Forms, new record to goal](forms.md)
- [Özet, the summary](ozet.md)
- [Empty, sample, problems and undo](states.md)
- [Colours, the contrast check, shared parts and the screen briefs](../../implementations/2026-12-30-design-foundations.md)
- [Hedef, the lake and the signature moment](../../implementations/2026-12-30-goal-lake.md)
- [2026-12-31 — Para ekle is a form like the others](../../implementations/2026-12-31-para-ekle.md)
- [2026-12-31 — An amount just added to a goal can be taken back](../../implementations/2026-12-31-take-money-back.md)
- [The name of the selected tab over the lake, on iOS 26](../../implementations/2027-01-01-tab-name-ios26.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
