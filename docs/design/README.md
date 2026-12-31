---
id: DESIGN-RULES
title: Design, the rules every screen shares
status: draft
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SRS, ARCHITECTURE, PARALLEL-WORK]
---

# Design, the rules every screen shares

[DESIGN.md](../../DESIGN.md) is the direction. This page is what follows from it for every screen; the briefs below say the rest. If a brief and this page disagree, the brief wins.

| Brief | Screen |
|-------|--------|
| [Hedef](screens/hedef.md) | The goal lake, adding money, details, further goals |
| [Özet](screens/ozet.md) | The lake card, what net worth is made of, months and years |
| [Aylar](screens/aylar.md) | The months, a month's categories and records |
| [Yatırım](screens/yatirim.md) | Portfolio, crypto, cash, returns, dollar assets |
| [Borç](screens/borc.md) | Instalment plans, loans, what the card will take |
| [Forms](screens/forms.md) | New record, asset, purchase, prices, debt, goal |
| [Settings, restore, lock](screens/settings-restore-lock.md) | Settings, backup, the restore preview, Face ID, the cover |
| [States](screens/states.md) | Empty, sample, damaged file, locked phone, full disk, undo |
| [Widgets](screens/widgets.md) | Home Screen and Lock Screen |
| [Texts](texts.md) | The words that appear on more than one screen |

Sample numbers are the sample ledger on 2026-12-29 (`-sample 1 -today 2026-12-29`).

Proposed decisions behind these pages: [two more colours](../architecture/adr/0020-two-more-colour-tokens.md), [what plays the drop](../architecture/adr/0021-what-plays-the-drop.md), [text on the lake](../architecture/adr/0022-text-on-the-lake.md), [a question before deleting](../architecture/adr/0025-ask-before-deleting.md), [what copying leaves behind](../architecture/adr/0026-what-is-copied-stays-and-expires.md).

## 1. Colour

- Use `Palette.…` (`Shared/Design/Colors.swift`) and iOS semantic colours. No numbers.
- **Secondary text is `Palette.ikincil`, never `.secondary`:** iOS's own is 3.4:1 on white. This includes section headers and footers, prompts, and the description in a `ContentUnavailableView`, which are `.secondary` unless you say otherwise. `Text.quiet()` does it.
- **On a filled button the label is `Palette.golUstu`.** White on dark göl is 2:1. `FilledButton` does it.
- **On a lake there are two inks:** `derin` on the sky, white on the water, in light and in dark. No tint, `.primary`, red or green there.
- Orange is for dots and bars, never text, and never on a grey track.
- Red and green text always comes with its sign or its word.
- CI fails on `.secondary`, `.tertiary` and hand-made colours in Swift. A Lock Screen widget may use them with `// contrast: vibrant on the Lock Screen` on the line.

## 2. Numbers

- `MoneyCore`'s `NumberFormat` writes every figure. Lira is `214.400 TL`, a percentage is `%43,9`. Never put a literal `%` in a text: pass the finished percentage as `%@`.
- **Rows and headings show whole lira,** `lira(_:)`, with `signedLira(_:)` for a result or a gain. **A single record, a price and an instalment show kuruş,** `price(_:in:)`: `2.400,00 TL`, `7,50 USD`. A lake's or a bowl's percentage is `progress(_:)`, which never says 100 before it is done.
- Every amount says `TL` or `USD`, except on a chart's axis, `compact(_:)`: `80b`, `80K`.
- **Dates and durations are the core's too,** in the app's language and never the phone's region: `Day.shortText` "15 Aralık" / "15 December", `Day.longText` "29 Aralık 2026" / "29 December 2026", `Month.name` "Aralık 2026", `Month.shortName` "Ara" / "Dec", `Month.whenText` "2030 Temmuz'da" / "in July 2030", `MonthSpan.text` "3 yıl 7 ay" / "3 years 7 months".
- Text styles: `.figure` for the one number a screen is about, `.figureSmall` for a pair of numbers, otherwise the row's own style with `.monospacedDigit()`.
- An amount never breaks or ends in "…": one line, `minimumScaleFactor(0.5)`.
- **Something missing** is a word, never 0 or a guess: "kur bilgisi yok", "Gelir yazılmamış". A dash alone isn't enough.
- **A partial total** says so in its own label, and the line below says what is missing: "Net varlık, eksik" and "Dolarla tuttuğun 1 varlık sayılmadı: dolar kuru yazılmamış." The figure keeps its normal colour.

## 3. Layout

- `NavigationStack`, inset grouped `List`, large title. Hedef is the only exception.
- Toolbar on every tab: "Ayarlar" (`gearshape`) leading, "Ekle" (`plus`) trailing with a label that says what it adds. Hedef has "Ayrıntılar" trailing instead.
- A list section is the card. Don't draw another one.
- `Shared/Design/Style.swift` has the few shared parts: `AmountRow`, `GaugeRow` (a bowl beside a name and an amount), `FigureHeader`, `CompareBar`, `MissingNote`, `FilledButton`, `Space`. The lake is in `Shared/Water`, the bowl in `Shared/Brand`.
- Bars that compare amounts with each other are `CompareBar`: no track, because a track says "of a limit".
- A bowl in a row is 44 pt and grows with the text up to 88; `GaugeRow` does it. The number is always written beside it, so the `Bowl` gets no label and VoiceOver skips it.

## Symbols and scenes

- `SymbolRow(.rent, bead: Palette.gider) { AmountRow(…) }` puts a symbol before a row. 26 pt, it grows with the text up to 44. At the accessibility sizes it goes, because the words need the whole width and it only repeats them.
- `category.drawing` and `kind.drawing` give the right one; a category of the person's own is a label (`.own`).
- The bead never says something new, and VoiceOver skips symbols and scenes.
- `EmptyPage(…, scene: .emptyJetty, …)` for a tab without records; `ScenePage` and `SceneImage` elsewhere, not `ContentUnavailableView`, which makes the drawing and the title one element: the audit then measures the title in the drawing. 240 pt wide, 150 at the accessibility sizes.
- **A new one:** draw it in `scripts/art/symbols.mjs` or `scenes.mjs`, run `node scripts/art/build.mjs --write` on a PC with VectorCraft, and look at it at 24 pt. No teardrop, coin, wallet, piggy bank or rising bars.

## 4. The largest text (AX1 to AX5)

- A row becomes a column: name, then amount, both leading. `AmountRow` and `GaugeRow` do it, and two steps earlier, from xxLarge on (`dynamicTypeSize.stacksRows`): a long amount leaves so little beside it that names would break inside a word. Do the same with any other `HStack` of text.
- A bowl goes above its texts, not beside them.
- A segmented control becomes a `Picker` in menu style: segments don't grow.
- Two amounts side by side become two rows. A table becomes one row per line, with the column's name before each number.
- Everything scrolls. Nothing is pinned except bars. No `lineLimit` on words.
- Test it with "Kredi kartı ödemesi" and 12.345.678 TL at AX5 on the small iPhone.

## 5. VoiceOver

- A row is one element, read as a sentence: "Kalan borç, 70.100 lira". `String.spoken` turns "TL" into "lira", the word people say. A note with an amount in it needs `spokenNote`, the same text with spoken amounts. A percentage, a minus and USD are spoken as they are written; how that sounds needs an iPhone. The readings in the briefs leave out what iOS adds by itself, such as "button" or "collapsed".
- Dots, bars, bowls and charts next to a written number are hidden. A chart has a summary label and keeps the system's audio graph.
- Headings are headings: section headers already are.
- A change the person made and can't hear is announced: `AccessibilityNotification.Announcement`.

## 6. Words

- Turkish is the key and is written first. "Sen". Short.
- State the number and stop. No "harika", "dikkat", "maalesef", exclamation marks, or advice.
- A year goes into a text as a `String`; as an `Int` it would be written "2.030".
- Turkish endings change with the word before them. Don't build "Ocak" + "'ta" in a view; `Month.whenText` does it.
- Copy texts from the tables. The app is in Turkish only ([ADR-0122](../architecture/adr/0122-turkish-only.md)). Shared words are in [texts.md](texts.md). `node scripts/design/texts.mjs hedef texts` prints the tables of those pages as JSON for your `Strings/` file.

## Backlinks
<!-- backlinks:start -->
- [Documentation map](../README.md)
- [Aylar, the months](screens/aylar.md)
- [Borç, instalments and loans](screens/borc.md)
- [Forms, new record to goal](screens/forms.md)
- [Hedef, the goal lake](screens/hedef.md)
- [Özet, the summary](screens/ozet.md)
- [Settings, backup, restore and the lock](screens/settings-restore-lock.md)
- [Empty, sample, problems and undo](screens/states.md)
- [Widgets](screens/widgets.md)
- [Yatırım, the investments](screens/yatirim.md)
- [Colours, the contrast check, shared parts and the screen briefs](../implementations/2026-12-30-design-foundations.md)
- [Özet, Aylar, Yatırım and Borç](../implementations/2026-12-30-list-screens.md)
- [Fixes after the design review and the attack with extreme data](../implementations/2026-12-30-review-fixes.md)
- [2026-12-31 — The shore and the bead, a question before deleting, copying, and a skeleton](../implementations/2026-12-31-shore-and-bead.md)
<!-- backlinks:end -->
