---
name: Şıp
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

# Design system: Şıp

> **PINNED DIRECTION, the brief wins.** This file starts as the owner's brief of 2026-12-30. Reviews and refinements work inside it. Changing the direction needs the owner's own words.

## Overview

**North Star: you put one in, the lake answers.** *Damlaya damlaya göl olur.* Şıp is the sound of one drop landing, and "şıp diye" means in an instant. When a drop lands, water throws up a column with a bead on top. That moment is the logo, the one signature animation, the one sound and the one celebratory haptic.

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
| App icon | | `#7FD6D0` over `#0B4F5C` | `#35B5B3` on `#071F26` |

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

Taken from the p of the wordmark: a dark ring holding water. The level is the percentage of the inside height.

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

- **Icon,** on a 100 grid: waterline y = 69; a column at x = 50 rising to y = 38, neck half-width 6.2, flaring to half-width 40 at the water; a bead at (50, 23), radius 8.6; two short ripple lines below.
- **Wordmark:** lower case **şıp**, standing on the waterline. The ı is the water column. Its dot has sunk and become the cedilla under the ş. The p's stem shifts and lightens under water.

## New record

The amount first and large, the keypad up, frequent categories as chips, three taps after the digits.

## Type and voice

San Francisco with Dynamic Type, tabular figures. Turkish "sen", short and calm. State the number and stop: no praise, scolding or alarm, and never advice on what to buy or sell.

## Never

Teardrop shapes, coins, wallets, piggy banks, rising-bar icons, a ₺ logo, hand-made glass, gradients as decoration.
