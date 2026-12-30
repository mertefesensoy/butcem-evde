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
- Under the tab bar the scene goes on in the colour of its lowest point. Above the line there is only sky.
- Over 100% the water stops at the line and the number goes on: `%104,2`.

### The text and the water
**Texts never move with the level; they change colour where the water covers them.** Lay the content out once in `derin`. Lay the same content over it in white, clipped to the water's shape (`.mask`), with `allowsHitTesting(false)` and `accessibilityHidden(true)`. Every part of every letter is then 5.4:1 or 9.2:1 at every level and size. The clipping shape includes the rising column, or the column would swallow the text behind it.

**The lake button is drawn once** and reads on both: `.borderedProminent`, capsule, `.tint(.white)`, label `derin`, ring `derin` 2 pt. On the sky the ring shows it, in the water the fill does.

### Largest text
Same content, no second layout. The lake is a `ScrollView` whose content is at least as tall as the screen (`scrollBounceBehavior(.basedOnSize)`); when the text needs more, the lake grows and scrolls with it, and the water stays the same share of it. The two columns become two rows. Behind the scroll view: `sig` above, the bottom's colour below, so a bounce shows no gap.

### Bars, in light and dark
The scene is as bright in dark mode, so white bar text would be 1.7:1. `toolbarBackground(Palette.sig, for: .navigationBar)`, `toolbarBackground(.visible, for: .navigationBar)` and `toolbarColorScheme(.light, for: .navigationBar)`: iOS ignores the scheme unless the background is visible. `.tint(Palette.derin)` on the bar's buttons. The tab bar: `toolbarBackground(.visible, for: .tabBar)` before iOS 26, untouched after. **Look at the status bar in the dark picture.**

## States

| State | What changes |
|---|---|
| No price yet | No number, so no lake: [below](#no-goal-yet) |
| No monthly saving | The date and duration become "Aylık birikim yazılmamış" |
| More than 99 years, or `timeLeft` is nil although something is saved monthly | "99 yıldan uzun sürer", no duration line |
| 100% or more | The date becomes "Göl doldu"; the duration line goes; Kalan is 0 TL; the button stays |
| A dollar asset in the goal account, no rate today | "Biriken, eksik" and the partial line under the two columns |
| Sample | The sample line sits between the bar and the goal line, in `derin`: "Örnek veriler" and a "Kapat" button |

### No goal yet
`ContentUnavailableView`, on the normal background: symbol `flag`, "Henüz hedef yok", "Fiyatını yaz; ne kadarının tamam olduğunu ve ne kadar süreceğini gör.", `FilledButton` "Hedef belirle". If the goal account or further goals have something in them, show the details list instead, with "Hedef belirle" as its first row.

## Adding money
"Para ekle" opens a sheet (`.medium`, `.large` at accessibility sizes): title "Para ekle", one amount field with the keypad up and the value it understood, "Vazgeç" and "Ekle". Footer: "Hedef hesabındaki Birikim'e eklenir. Başka bir hesabından aldıysan oradaki tutarı da düşür."
It is saved first. Then the sheet closes, and when it is gone the moment starts: the old level and numbers stay until the drop lands at 380 ms.

### Where the drop falls
At 72% of the width, beside the percentage, not over it. The mark's 100 grid is 240 pt here. Everything that moves is `derin`. Reduce Motion: old and new scene crossfade in 250 ms, with the sound and haptic at its start.

**What plays it: "Para ekle" on the main goal, and on a further goal (in its bowl, 100 grid = the bowl's diameter).** A new record, a purchase or an edit doesn't, even of the kind Yatırım: none of them raises water the person is looking at. The level then moves in 400 ms without a bounce, drop or sound.

## Ayrıntılar, a pushed list

1. **"Örnek araç"** as header: Fiyatı 900.000 TL · Elindeki katkı 350.000 TL · Hedef hesabı 45.300 TL · Kalan 504.700 TL · "Hedefi düzenle".
2. **"Ne kadar sürer?":** Aylık birikim **12.000 TL**, a `Slider` over `SavingTrial` (100 to 30.000 TL in steps of 100), then **3 yıl 7 ay** in `.figureSmall` and "2030 Temmuz'da olur". Moving it only tries; nothing is saved. Without a saved amount it starts at what would take three years. Footer: "Kaydırarak dene. Getiri hesaba katılmaz; hedefin fiyatıyla birikimin aynı oranda arttığı varsayılır." Hidden at 100%.
3. **"Hedef hesabı":** Kâr / zarar **+3.300 TL (%7,9)** · Örnek Hisse C, "300 × 151,00 TL", 45.300 TL (opens the asset form; swipe deletes) · "Varlık ekle". Empty: only the button, footer "Bir varlık eklerken “Hedef hesabına ait”i açarsan burada birikir."
4. **"Diğer hedefler":** a `GaugeRow` each: bowl, "Örnek tatil", "21.000 / 60.000 TL" and **%35,0**, and with a monthly saving "2028 Ocak'ta olur". A tap edits, a 44 pt `plus.circle` adds money, a swipe deletes with [undo](states.md#undo). Last row "Hedef ekle".

## VoiceOver
Order: percentage, goal, saved, left, button. "Örnek araç, %43,9, 2030 Temmuz'da olur, 3 yıl 7 ay, ayda 12.000 lira" (one element) · "Hedef, 900.000 lira" · "Biriken, 395.300 lira" · "Kalan, 504.700 lira" · "Para ekle". When the drop lands after 5.000 TL: "%44,5. Biriken 400.300 lira." The slider's value is spoken with the duration: "12.000 lira, 3 yıl 7 ay".

## Not here
No chart, bowl, icon or picture of the goal on the lake, no edit controls, no praise at 100%, no ripples or waves at rest, no percentage in the tab bar.

## Texts

| Türkçe | English |
|---|---|
| Ayrıntılar | Details |
| Biriken | Saved |
| Biriken, eksik | Saved, partial |
| Para ekle | Add money |
| %@, ayda %@ | %@ at %@ a month |
| Aylık birikim yazılmamış | No monthly saving entered |
| 99 yıldan uzun sürer | Takes more than 99 years |
| Göl doldu | The lake is full |
| Henüz hedef yok | No goal yet |
| Fiyatını yaz; ne kadarının tamam olduğunu ve ne kadar süreceğini gör. | Enter its price to see how much is done and how long it will take. |
| Hedef belirle | Set a goal |
| Hedefi düzenle | Edit goal |
| Hedef hesabındaki Birikim'e eklenir. Başka bir hesabından aldıysan oradaki tutarı da düşür. | Added to “Birikim” in the goal account. If it came from another account, lower that amount too. |
| Fiyatı | Price |
| Elindeki katkı | What you already have |
| Hedef hesabı | Goal account |
| Ne kadar sürer? | How long will it take? |
| Aylık birikim | Monthly saving |
| Kaydırarak dene. Getiri hesaba katılmaz; hedefin fiyatıyla birikimin aynı oranda arttığı varsayılır. | Slide to try it. Returns aren't counted; the price and your savings are assumed to grow at the same rate. |
| Bir varlık eklerken “Hedef hesabına ait”i açarsan burada birikir. | Assets you mark “In the goal account” are collected here. |
| Diğer hedefler | Other goals |
| Hedef ekle | Add a goal |
| %@ / %@ | %@ / %@ |
| %@: para ekle | Add money to %@ |
| %@. Biriken %@. | %@. Saved %@. |
| %@ Ocak'ta olur | There by January %@ |
| %@ Şubat'ta olur | There by February %@ |
| %@ Mart'ta olur | There by March %@ |
| %@ Nisan'da olur | There by April %@ |
| %@ Mayıs'ta olur | There by May %@ |
| %@ Haziran'da olur | There by June %@ |
| %@ Temmuz'da olur | There by July %@ |
| %@ Ağustos'ta olur | There by August %@ |
| %@ Eylül'de olur | There by September %@ |
| %@ Ekim'de olur | There by October %@ |
| %@ Kasım'da olur | There by November %@ |
| %@ Aralık'ta olur | There by December %@ |

The year goes in as a `String`: an `Int` in a `Text` would be written "2.030".

## Backlinks
<!-- backlinks:start -->
- [Design, the rules every screen shares](../README.md)
- [Özet, the summary](ozet.md)
- [Empty, sample, problems and undo](states.md)
- [Colours, the contrast check, shared parts and the screen briefs](../../implementations/2026-12-30-design-foundations.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
