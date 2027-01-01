---
name: Bütçem Evde
description: A calm budget app where money saved is water in a lake. You put one in, the lake answers.
colors:
  sig: "#7FD6D0"
  derin: "#0B4F5C"
  gol: "#0B6E75"
  su: "#1C8F92"
  halka: "#0B4F5C"
  uzak: "#6CC5C1"
  kum: "#DDF4F1"
  dip: "#094450"
  enDip: "#073944"
  gelir: "#1F7F42"
  gider: "#D96B00"
  yatirim: "#0062CC"
  kotu: "#C9241A"
  ikincil: "#636369"
  golUstu: "#FFFFFF"
colors-dark:
  sig: "#7FD6D0"
  derin: "#0B4F5C"
  gol: "#5CC8CF"
  su: "#35B5B3"
  halka: "#DDF4F1"
  uzak: "#6CC5C1"
  kum: "#DDF4F1"
  dip: "#094450"
  enDip: "#073944"
  gelir: "#32D15B"
  gider: "#FF9F0A"
  yatirim: "#409CFF"
  kotu: "#FF6961"
  ikincil: "#EBEBF5@0.6"
  golUstu: "#071F26"
---

# Design system: Bütçem Evde

> **PINNED DIRECTION, the brief wins.** This file starts as the owner's brief of 2026-12-30, with the owner's three later decisions of that day: the name ([ADR-0120](docs/architecture/adr/0120-name-butcem-evde.md)), the app icon ([ADR-0121](docs/architecture/adr/0121-lake-and-wallet-icon.md)) and Turkish only ([ADR-0122](docs/architecture/adr/0122-turkish-only.md)). Reviews and refinements work inside it. Changing the direction needs the owner's own words.

## Overview

**North Star: you put one in, the lake answers.** *Damlaya damlaya göl olur.* When a drop lands, water throws up a column with a bead on top. That moment is the picture in the icon, the one signature animation, the one sound ("şıp") and the one celebratory haptic.

Everything else is a quiet iPhone app: system navigation, lists, sheets and controls.

## Colors

| Role | Token | Light | Dark |
|---|---|---|---|
| Sky of a lake scene (*Sığ*) | `sig` | `#7FD6D0` | `#7FD6D0` |
| The lake (*Derin*) | `derin` | `#0B4F5C` | `#0B4F5C` |
| The gauge's ring | `halka` | `#0B4F5C` | `#DDF4F1` |
| Controls (*Göl*) | `gol` | `#0B6E75` | `#5CC8CF` |
| The far bank of a lake (proposed) | `uzak` | `#6CC5C1` | `#6CC5C1` |
| The lake's two depths (proposed) | `dip`, `enDip` | `#094450`, `#073944` | the same |
| Land in a scene (proposed) | `kum` | `#DDF4F1` | `#DDF4F1` |
| Submerged details (*Su*) | `su` | `#1C8F92` | `#35B5B3` |
| Secondary text (proposed) | `ikincil` | `#636369` | `#EBEBF5` at 60% |
| Text on a filled *Göl* control (proposed) | `golUstu` | `#FFFFFF` | `#071F26` |

The app icon has its own table, under [Icon and wordmark](#icon-and-wordmark).

Income, spending, investing and loss keep the demo's colour sets. Everything else is an iOS semantic colour.

- Derin on Sığ is 5.4:1 and white on Göl is 6.0:1.
- Sığ on white is only 1.7:1, so it never carries text or meaning without a dark ring.
- Spending orange is 3.5:1 on white: dots and bars only, never text.
- Secondary text is `ikincil`, not iOS's own, which is 3.4:1 on white ([ADR-0020](docs/architecture/adr/0020-two-more-colour-tokens.md), proposed).
- Text on a filled göl control is `golUstu`; white on dark göl is 2:1.
- On a lake there are two inks: `derin` on the sky, white on the water.
- Orange never lies on a grey track.
- With Increase Contrast, `gol`, `ikincil`, income, spending, investing and loss get stronger values (`high` in `scripts/design/tokens.mjs`).
- **Colour is never the only signal.**

## Water

The level is always a true number. There are two ways to show it.

### The lake, a scene used twice

- **Hedef** is a full-screen lake. The bottom is 0, a dotted line near the top is the goal price, and the water stands at the real percentage (sample: 43,9%). The percentage is large in the sky, with "2030 Temmuz'da olur" under it. Saved, remaining and the add button sit in the water. Text turns white where water covers it. At 100% it says "Göl doldu".
- **Özet** has one lake card. Its full height is everything owned, money in hand included, the water is net worth, the sky is debt (sample: 284.500 owned, 70.100 owed, 75,4% water). Money in hand below zero is sky too. If more is missing than owned it is empty, and the text says so. The small net worth widget is the same card (proposed).
- **The shore (proposed):** a far bank stands behind the water and two steps of depth lie under it. All of them are measured from the surface, the bank stays in the lowest third of the sky, and none has a straight edge, so the one straight line is always the level.

### The bowl, a small round gauge

A dark ring holding water. The level is the percentage of the inside height.

- Used for each instalment plan's paid share (sample 4/9, 2/6, 11/24), the month's savings rate, extra goals, and widgets.
- A bowl's number always stands beside it.
- **Full always means done.** Never for spending against a limit, or for something bad growing.
- On the Lock Screen: one colour, no amounts.

Aylar, Yatırım and Borç are native lists with at most one chart, and no lake. The logo itself never fills or changes.

## The bead, on pages without water (proposed)

Aylar, Yatırım, Borç and the forms have no lake, because water is always a number. What makes them ours is the bead: the solid dot that falls into the lake, and the wallet's clasp in the icon. [How it was chosen](docs/design/directions/README.md).

- **Symbols of our own** for every category and kind of asset: one line, 1.8 on a grid of 24, and **exactly one solid bead**, on the part that does the work: the lamp's light, the key's hole, the signal's source. The line is `halka`; the bead has the colour the row means already, income, spending, investing or debt, and otherwise `halka`. A dot alone, as in front of "Gelir", is the same bead.
- **iOS's own symbols stay** in bars, menus and buttons.
- **Scenes** on pages with nothing to show, or that can't show it: one place, the shore, seen in a pebble of `sig`. The house for the first start, a washing line with blank pages for Aylar, a plant for Yatırım, a jetty with nothing tied to it for Borç, the empty bowl for Hedef; the shut house for the lock, the broken jetty for a damaged file, a bottle with a letter for a file from a newer version. The lake in them lies flat and far away and never has a height.
- They are drawn with VectorCraft by `scripts/art/build.mjs`; the largest is 4 KB.

## The signature moment

Only when money goes into savings or a goal:

| Time | What happens |
|---|---|
| 0 to 380 ms | The bead falls |
| 380 ms | It lands: the sound, a light haptic, the numbers change |
| to 900 ms | The column rises and sinks |
| by 980 ms | The water rests at its new level |

A second tap finishes it at once. Spending, losses and debt just move the level, with no drop and no sound. With Reduce Motion it is a crossfade. VoiceOver announces the new percentage. What counts as money going into savings or a goal is proposed in [ADR-0021](docs/architecture/adr/0021-what-plays-the-drop.md): "Para ekle", on the main goal or a further one. The sound is a synthesised drip under 0.2 s; it obeys the silent switch and has a setting.

## Icon and wordmark

- **App icon:** the lake in an inner frame, and a wallet with a ₺ that breaks out of its lower right corner. The drawing is [icon-light.svg](brand/source/icon-light.svg), square and full-bleed; iOS rounds the corners. On the splash and in store pictures the wallet may cross the icon's real edge.

  | Part | Light | Dark | Tinted |
  |---|---|---|---|
  | Frame, outlines, the clasp's dot | `#0B4F5C` | `#041318` | `#1B1B1D` |
  | Sky | `#7FD6D0` | `#0C3A43` | `#4A4A4D` |
  | Water, column, bead | `#0B6E75` | `#35B5B3` | `#9A9A9E` |
  | Wallet, the banknote's dot | `#FFFFFF` | `#EAF7F5` | `#FFFFFF` |
  | Clasp | `#7FD6D0` | `#7FD6D0` | `#B8B8BC` |
  | Banknote | `#1C8F92` | `#1C8F92` | `#7C7C80` |
  | ₺ | `#0B4F5C` | `#0B4F5C` | `#1B1B1D` |

- **Wordmark:** lower case **bütçem evde** in Gabarito SemiBold, as outlines, standing on the waterline. The ü's two dots and the ç's cedilla are round drops of one size. On the lake the ç's drop is under the water, in `sig`.
- **Inside the app** the mark stays as it was, on a 100 grid: waterline y = 69; a column at x = 50 rising to y = 38, neck half-width 6.2, flaring to half-width 40 at the water; a bead at (50, 23), radius 8.6; two short ripple lines below. The signature moment moves it.

## Store pictures

One drawing, cropped into six pictures ([store pack](store/README.md#the-pictures)): a house cut open, one room per picture, and the app's screen is a thing in that room. They follow the rules above, with these of their own:

- Only the colours of this page. Lines are `derin` in a light room and `kum` in a dark one. No gradient, no shadow.
- A screen is a real capture with the sample data. A level that is drawn outside a screen shows the same true number.
- Captions in Gabarito, two short lines and one below, at the same place in every picture, at least 4.5:1 on one plain colour.
- Nothing that matters comes closer than 84 to a seam or a corner (a picture is 1320 wide).
- No claims, ratings or advice. The wallet with its ₺ may appear, as in the icon.

## New record

The amount first and large, the keypad up, frequent categories as chips, three taps after the digits.

## Type and voice

San Francisco with Dynamic Type, tabular figures. Turkish "sen", short and calm. State the number and stop: no praise, scolding or alarm, and never advice on what to buy or sell.

## Never

Teardrop shapes, coins, wallets, piggy banks, rising-bar icons, a ₺ logo, hand-made glass, gradients as decoration. The wallet and its ₺ are allowed in the app icon and in store pictures, and nowhere else.
