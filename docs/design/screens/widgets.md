---
id: SCREEN-WIDGETS
title: Widgets
status: draft
date: 2026-12-30
owner: Mert Efe Şensoy
related: [DESIGN-RULES, SRS]
---

# Widgets

[Shared rules](../README.md) · [FR-WID-001](../../srs/SRS.md#fr-wid-001) · [FR-LAK-003](../../srs/SRS.md#fr-lak-003)

**What the person wants:** one number at a glance, without showing it to everyone else.

Three widgets, read from the snapshot only. `containerBackground` is the system background; no lake, because the lake is a scene of two screens. Margins are the system's. Each opens its tab.

## Hedef (small, circular, rectangular, inline)

| Size | Shows |
|---|---|
| Small | Bowl 64 pt top leading at 43,9% · **%43,9** (`.title2`, bold) · "Örnek araç" (`.subheadline`) · "504.700 TL kaldı" (`.footnote`, `ikincil`) |
| Circular | The bowl alone, one colour, filling the circle |
| Rectangular | The bowl leading, then "Hedef" and "%43,9" |
| Inline | "Hedef %43,9" |

At 100%: "Göl doldu" instead of the last line.

## Net varlık (small)
"Net varlık" (`.subheadline`, `ikincil`) · **214.400 TL** (`.title2`, bold, shrinks to half) · at the bottom "Kalan borç 70.100 TL" (`.footnote`). No bowl. A partial total must say "Net varlık, eksik"; the snapshot can't tell yet, so it needs a flag for a missing dollar rate.

## Taksitler (small, medium, rectangular)
The next payment day and what falls on it. Sample: **10 Ocak 2027**.

| Size | Shows |
|---|---|
| Small | "Sıradaki taksit" · **10 Ocak** · "3 taksit" · 8.150,00 TL |
| Medium | The date as heading, then up to three rows: Beyaz eşya 1.850,00 TL · Telefon taksiti 2.400,00 TL · İhtiyaç kredisi 3.900,00 TL. More: "ve 2 taksit daha" |
| Rectangular | "10 Ocak" and "3 taksit". No amount |

The timeline has an entry for every midnight up to the day after the next payment, because an instalment counts as paid on its day. Nothing left: "Taksit yok".

## Amounts
**On a locked phone no amount and no name should appear.** What iOS gives, from [Apple's article](https://developer.apple.com/documentation/widgetkit/creating-a-widget-extension#Hide-sensitive-content):

- Mark every amount and name `.privacySensitive()` and draw the locked layout when `redactionReasons.contains(.privacy)`. **iOS asks for it only if the person turned off access while locked** in Settings, Face ID & Passcode. With access allowed, a Home Screen widget in Today View or StandBy shows its amounts on a locked phone.
- Data Protection on the widget extension (`NSFileProtectionComplete`) hides everything without asking, but for the whole extension, so the Lock Screen bowl would go too. Home Screen widgets would need an extension of their own. **Open question for the lead:** without it [FR-WID-001](../../srs/SRS.md#fr-wid-001) is met only as far as the person's iOS setting allows.

| Widget | Locked layout |
|---|---|
| Hedef small | Bowl and percentage |
| Net varlık | "Net varlık" and "Kilidi açınca görünür" |
| Taksitler small and medium | The date and "3 taksit" |

- **Lock Screen sizes never have an amount or a name,** locked or not.
- **While the app's own lock is on,** Home Screen widgets always show the locked layout. The app writes that setting to the app group's `UserDefaults`, because the snapshot doesn't hold it.
- The sample never reaches a widget.

## Looks
- Full colour: tokens as in the app. Tinted, clear and Lock Screen: `Bowl` draws itself in one solid colour with the empty part clear; the number is `widgetAccentable()`.
- Lock Screen: `.secondary` is allowed there with `// contrast: vibrant on the Lock Screen`.
- StandBy removes the background; nothing depends on it.
- **Largest text:** `ViewThatFits` drops the last line first, then the name. The percentage, the net worth or the date always stays.

## No data yet
"Henüz hedef yok", "Henüz kayıt yok" or "Taksit yok", with nothing else. No snapshot, or a day after its `lastDay` (62 days without opening the app): "Güncellemek için uygulamayı aç". The gallery's preview uses the sample's numbers.

## VoiceOver
Circular: "Hedef, %43,9". Small: "Örnek araç, %43,9, 504.700 lira kaldı"; locked: "Hedef, %43,9". Net varlık locked: "Net varlık, kilidi açınca görünür".

## Not here
No chart, button, wordmark, icon, date of the last update, or sentence that tries to motivate.

## Texts

| Türkçe | English |
|---|---|
| %@ kaldı | %@ left |
| Hedef %@ | Goal %@ |
| Taksitler | Instalments |
| Sıradaki taksit | Next instalment |
| %lld taksit | one: %lld instalment / other: %lld instalments |
| ve %lld taksit daha | one: and %lld more instalment / other: and %lld more instalments |
| Taksit yok | No instalments |
| Kilidi açınca görünür | Shown when unlocked |
| Güncellemek için uygulamayı aç | Open the app to update |
| Hedefinin ne kadarının tamam olduğunu gör. | See how much of your goal is done. |
| Net varlığını gör. | See your net worth. |
| Sıradaki taksitlerini ve gününü gör. | See your next instalments and their day. |

## Backlinks
<!-- backlinks:start -->
- [Design, the rules every screen shares](../README.md)
- [Colours, the contrast check, shared parts and the screen briefs](../../implementations/2026-12-30-design-foundations.md)
- [Widgets, Siri and reminders](../../implementations/2026-12-30-widgets-siri-reminders.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
