---
name: Bütçem Evde
description: A calm budget app where money saved is water in a lake. You put one in, the lake answers.
colors:
  sig: "#7FD6D0"
  derin: "#0B4F5C"
  gol: "#0B6E75"
  su: "#1C8F92"
  halka: "#0B4F5C"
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
- **Colour is never the only signal.**

## Water

The level is always a true number. There are two ways to show it.

### The lake, a scene used twice

- **Hedef** is a full-screen lake. The bottom is 0, a dotted line near the top is the goal price, and the water stands at the real percentage (sample: 43,9%). The percentage is large in the sky, with "2030 Temmuz'da olur" under it. Saved, remaining and the add button sit in the water. Text turns white where water covers it. At 100% it says "Göl doldu".
- **Özet** has one lake card. Its full height is everything owned, the water is net worth, the sky is debt (sample: 284.500 owned, 70.100 owed, 75,4% water). If debt exceeds assets it is empty, and the text says so.

### The bowl, a small round gauge

A dark ring holding water. The level is the percentage of the inside height.

- Used for each instalment plan's paid share (sample 4/9, 2/6, 11/24), the month's savings rate, extra goals, and widgets.
- A bowl's number always stands beside it.
- **Full always means done.** Never for spending against a limit, or for something bad growing.
- On the Lock Screen: one colour, no amounts.

Aylar, Yatırım and Borç are native lists with at most one chart, and no lake. The logo itself never fills or changes.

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

## New record

The amount first and large, the keypad up, frequent categories as chips, three taps after the digits.

## Type and voice

San Francisco with Dynamic Type, tabular figures. Turkish "sen", short and calm. State the number and stop: no praise, scolding or alarm, and never advice on what to buy or sell.

## Never

Teardrop shapes, coins, wallets, piggy banks, rising-bar icons, a ₺ logo, hand-made glass, gradients as decoration. The wallet and its ₺ are allowed in the app icon and in store pictures, and nowhere else.
