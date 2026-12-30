---
id: IMPL-2026-12-30-butcem-evde
title: The name Bütçem Evde, the wallet icon, and Turkish only
status: in-progress
date: 2026-12-30
owner: Mert Efe Şensoy
related: [ADR-0120, ADR-0121, ADR-0122, IMPL-2026-12-30-brand-and-sound]
---

# 2026-12-30: The name Bütçem Evde, the wallet icon, and Turkish only

**Status:** In progress. The script checks and the iOS build pass, and the name fits on the Home Screen; the tests aren't green yet.
**Branch:** `agent/butcem-evde`

---

## 1. Problem / Motivation

The owner decided three things on the day of the build: the name ([ADR-0120](../architecture/adr/0120-name-butcem-evde.md)), the app icon ([ADR-0121](../architecture/adr/0121-lake-and-wallet-icon.md)) and one language ([ADR-0122](../architecture/adr/0122-turkish-only.md)). All three touch files that several sessions work on, so they came on one short branch.

## 2. What Changed

| File | Change |
|------|--------|
| `scripts/brand/build.mjs`, `raster.mjs` | The new icon in three looks and the new wordmark, from one geometry. The rasteriser learned strokes and clipping |
| `scripts/brand/gabarito.json`, `outlines.py` | The eight letters as outlines, with the font's version, licence and SHA-256, and the script that took them out of the font |
| `scripts/brand/name.mjs` | The search for the old name and for wrong spellings of the new one. CI runs it through `build.mjs` |
| `scripts/brand/small-sizes.mjs`, `docs/pictures/icon-small-sizes.png` | The icon at 60, 40 and 29 px, to look at |
| `brand/`, `App/Assets.xcassets/AppIcon.appiconset` | The drawings; the şıp wordmark is gone, and the files lost the prefix `sip-` |
| `Shared/Brand/BrandShapes.swift`, `WordmarkInLake.swift` | The new wordmark. The mark, bowl and colours are the same |
| `scripts/xcode/project.mjs`, `Sip.xcodeproj`, `Config/*.entitlements`, `MoneyCore.swift` | Name, bundle ids, app group, languages |
| `App/InfoPlist.xcstrings`, `App/AppShortcuts.xcstrings` | Name, the Face ID question and Siri's phrases, Turkish only |
| `Strings/*.json`, `Shared/Localizable.xcstrings`, `scripts/strings/build.mjs` | Turkish only; English is refused, and `--drop-english` removes it |
| `docs/design/**`, `scripts/design/texts.mjs` | The briefs' text tables have one column |
| `App/Summary/SummaryScreen.swift` | One line on the empty first page: what you write stays at home |
| `Backup.swift` | The backup file is called "Bütçem Evde yedek 2026-12-29.json". Its keys are unchanged |
| `store/**`, `scripts/store/check.mjs` | Title, subtitle, new keywords, Turkish only; the English texts are gone |
| Tests | Name, bundle id, three equal drops, every stored word has a label, an English phone shows Turkish |

## 3. Implementation Approach

**The icon** is the owner's SVG, built from numbers. `icon-light.svg` equals the file they sent, byte for byte (SHA-256 `d10b49da…3a8a51f3`), and dark and tinted differ in colours only. The PNGs are drawn by `raster.mjs`: a stroke becomes one area made of capsules, one for each straight piece, all running the same way round; the lake is painted on its own and then cut out by the inner frame, so no sky shows along the water's edge.

**The wordmark** uses Gabarito SemiBold (weight 600 of the variable font), version 1.000, © 2023 The Gabarito Project Authors, SIL Open Font License 1.1, from `google/fonts` at `6e618b08`. The licence allows outlines in a logo. The font itself isn't in the repository. Letters are set with the font's own widths and no kerning, as in the owner's PDF.

**The name search** (`check()`: no input; returns problems and the matches that remain) reads every file git tracks except `demo/`. It looks for "Şıp" in every spelling and for "Butcem Evde" and its relatives everywhere, and for "sip" inside any word in what a person can see: `App`, `Shared`, `Widgets`, `Strings`, `Config`, `store`. A match needs a reason in `ALLOWED`; a reason that no match needs is an error too. Ten planted mistakes and six right texts prove that it can fail and that it doesn't cry wolf.

**After merging a branch that still has English texts:** take that branch's side of the fragment, then run `node scripts/strings/build.mjs --drop-english` and `node scripts/design/texts.mjs --drop-english`. Both can run any number of times.

## 4. Mathematical / Statistical Details

The font has 1000 units per em; the wordmark's grid has 100. The drops are circles of radius 6.6 on that grid: the ü's at (74, −62.9) and (95, −62.9), the ç's at (177.2, 15), and at (177.2, 20) on the lake, whose surface is at −0.8. These are the numbers in the owner's PDF, read from its drawing commands. Every letter's place agrees with the PDF within 0.05 units, which is the rounding inside the PDF.

A quadratic curve with ends P, R and control point Q is the cubic with control points P + ⅔(Q − P) and R + ⅔(Q − R), exactly.

## 5. Design Decisions

| Decision | Alternatives considered | Why this one |
|----------|------------------------|--------------|
| The icon's PNGs come from our own rasteriser | A browser's picture | CI can draw and compare them with nothing but Node |
| Search for the name in every file, with written exceptions | Only the four places the owner named | A leftover in a script or document comes back into the app sooner or later |
| The search runs inside the brand check | A step of its own in `ci.yml` | That file was being rewritten on another branch |
| English texts are deleted from the fragments | Keep them, unused | Half of them would be out of date by the time somebody needs them; the history has them |
| "bütçe" stays in the store keywords | Drop it, because "Bütçem" is in the title | It is another word form, and Apple doesn't say that it matches Turkish forms |
| Three PNGs | A layered `.icon` | Xcode draws a shine into the layered one ([ADR-0121](../architecture/adr/0121-lake-and-wallet-icon.md)) |
| No name on the launch screen | A splash with the wordmark | The app never had one: iOS shows a plain page for a moment. The owner allowed one, but didn't ask for it |

## 6. Verification

- [x] `icon-light.svg` equals the owner's file. The three PNGs were compared with Chrome's drawings of the SVGs: under 0.03% of the pixels differ by more than 48 of 255, all of them on edges, where the two soften differently
- [x] The wordmark in `BrandShapes.swift` was read back out of the Swift file and drawn: no pixel differs from the kit's picture
- [x] Every script check in `ci.yml` passes here
- [x] MoneyCore's tests on Linux, with the golden numbers: green in [run 52687018975](https://github.com/mertefesensoy/sip/actions/runs/52687018975). This work changes only the app group and the backup's file name there
- [x] The app builds without a warning, Xcode 27.2, iOS 27.2 SDK, [run 52687018975](https://github.com/mertefesensoy/sip/actions/runs/52687018975). In the built app the display name is "Bütçem Evde", the identifier `com.mertefesensoy.butcemevde`, and Turkish the only language
- [x] The tests pass on the simulator ([run 52715070603](https://github.com/mertefesensoy/sip/actions/runs/52715070603); one of 29 interface tests skipped itself there and passed in [run 52710063799](https://github.com/mertefesensoy/sip/actions/runs/52710063799))
- [x] A layered `.icon` was tried and dropped. Three layers, one picture per look; stacked, they equal the flat pictures within 1 of 255. `actool` 27.2 compiled them without a warning, and all nine pictures were in the app ([run 52687018975](https://github.com/mertefesensoy/sip/actions/runs/52687018975)). But Xcode's own flat icon, which iOS 17 to 25 show, got a bright rim: up to (180, 205, 210) where the frame is (11, 79, 92). A build with only PNGs has no rim there. How iOS 26 draws the layers wasn't needed for the decision
- [ ] Needs an iPhone: does Siri understand "Bütçem Evde ile kayıt ekle"?

### The owner's CHECK list

| Check | Result |
|---|---|
| The icon at 60, 40 and 29 px | Looked at, see [below](#the-icon-at-small-sizes). At exactly 29 px the ₺ can't be read |
| The icon on the Home Screen in light, dark and tinted | Light: seen on the iPhone SE and at 390 pt. Dark and tinted: open, the simulator keeps every icon light. The owner can look on a phone |
| "Bütçem Evde" under the icon on the smallest iPhone | It fits, light and dark ([picture](../pictures/after/home-screen-se.png)). No shorter label |
| Search for "Şıp", "şıp" and "sip" | Done, [every match below](#what-remains-of-the-old-name) |
| Trademark and App Store name | On the owner's list in [MORNING.md](../../MORNING.md) |
| Golden numbers and CI | The golden numbers are green, [run 52687018975](https://github.com/mertefesensoy/sip/actions/runs/52687018975). The iOS jobs are open |

### The icon at small sizes

![The icon at 60, 40 and 29 px in light, dark and tinted](../pictures/icon-small-sizes.png)

`node scripts/brand/small-sizes.mjs` draws it from the pictures the app ships: light, dark and tinted from top to bottom; 60, 40 and 29 px from left to right, each at its true size and five times as large. iOS uses its own filter and lays a tint over the third look, so a phone will differ a little.

- **60 px:** everything can be read, also the clasp's dot.
- **40 px:** the lake, the bead, the wallet and both bars of the ₺ can be told apart. The banknote is a green strip with a light dot.
- **29 px:** the lake, the bead and the wallet hold in all three looks. The ₺ is a dark knot: its two bars run together, and only somebody who knows it sees a ₺. The clasp is a coloured spot.

iPhones draw these icons with two or three pixels per point, so a 29 pt icon in Settings has 58 or 87 px, and the smallest one, 20 pt in a notification, has at least 40 px.

### What remains of the old name

`node scripts/brand/name.mjs --table` prints this table at any time, for the app, the widgets, the String Catalog and the store pack. The line numbers are those of the day.

| Place | Text files read | Match | Where | Why it stays |
|---|---|---|---|---|
| String Catalog | 16 | none | | |
| Store pack | 9 | none | | |
| Widgets | 1 | "Sip" | `Widgets/SipWidgetsBundle.swift`, the file's name | the name of a source file; the built app doesn't have it |
| Widgets | 1 | "Sip" | `Widgets/SipWidgetsBundle.swift`, line 6: `struct SipWidgetsBundle: WidgetBundle {` | a type in the code |
| App | 58 | "Sip" | `App/SipApp.swift`, the file's name | the name of a source file; the built app doesn't have it |
| App | 58 | "Sip" | `App/SipApp.swift`, line 6: `struct SipApp: App {` | a type in the code |
| App and widgets | 26 | "sip" | `Shared/Widgets/SnapshotEntry.swift`, line 38: `static func url(_ tab: String) -> URL? { URL(string: "sip:\(tab)") }` | the link from a widget to a tab; iOS opens it, nobody reads it |
| App and widgets | 26 | "sip" | `Shared/Widgets/SnapshotEntry.swift`, line 39: `static func tab(in url: URL) -> String? { url.scheme == "sip" ? url.ab` | the link from a widget to a tab; iOS opens it, nobody reads it |
| Settings of the targets | 3 | "Sip" | `Config/Sip.entitlements`, the file's name | the name of a source file; the built app doesn't have it |
| Settings of the targets | 3 | "Sip" | `Config/SipWidgets-Info.plist`, the file's name | the name of a source file; the built app doesn't have it |
| Settings of the targets | 3 | "Sip" | `Config/SipWidgets.entitlements`, the file's name | the name of a source file; the built app doesn't have it |

The target is still called `Sip`, so inside the built app the executable and `CFBundleName` are `Sip` and `SipWidgets`. iOS shows `CFBundleDisplayName`, which is "Bütçem Evde" for both; a test reads it for the app.

`node scripts/brand/name.mjs --list` also shows the matches nobody sees in the app: the drop's sound in `DESIGN.md` and `PRODUCT.md`, the rule itself in `CLAUDE.md`, [ADR-0120](../architecture/adr/0120-name-butcem-evde.md), this record, the planted mistakes of the checks, and the night plan, which was finished before the change. Outside those four places the search looks for "Şıp" and "Butcem Evde" but not for "sip": the repository, `Sip.xcodeproj`, the targets and the module keep that name, as the owner said.

## 7. Related Docs

- [Design system](../../DESIGN.md) · [Product](../../PRODUCT.md) · [Store pack](../../store/README.md) · [Morning page](../../MORNING.md)

## Backlinks
<!-- backlinks:start -->
- [Günaydın Mert](../../MORNING.md)
- [Documentation map](../README.md)
- [Brand drawings, the bowl and the drip](2026-12-30-brand-and-sound.md)
<!-- backlinks:end -->
