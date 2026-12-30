---
id: IMPL-2026-12-30-butcem-evde
title: The name Bütçem Evde, the wallet icon, and Turkish only
status: in-progress
date: 2026-12-30
owner: Mert Efe Şensoy
related: [ADR-0120, ADR-0121, ADR-0122, IMPL-2026-12-30-brand-and-sound]
---

# 2026-12-30: The name Bütçem Evde, the wallet icon, and Turkish only

**Status:** In progress. The script checks pass; the iOS build, its tests and the Home Screen pictures are still to come.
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
| No name on the launch screen | A splash with the wordmark | The app never had one: iOS shows a plain page for a moment. The owner allowed one, but didn't ask for it |

## 6. Verification

- [x] `icon-light.svg` equals the owner's file. The three PNGs were compared with Chrome's drawings of the SVGs: under 0.03% of the pixels differ by more than 48 of 255, all of them on edges, where the two soften differently
- [x] The wordmark in `BrandShapes.swift` was read back out of the Swift file and drawn: no pixel differs from the kit's picture
- [x] Looked at: the icon at 60, 40 and 29 px in the three looks, enlarged, beside the owner's page of small sizes. The ₺, the clasp and the bead can be told apart at 29 px; the banknote's dot is one or two pixels there
- [x] Every script check in `ci.yml` passes here
- [ ] MoneyCore's tests on Linux, with the golden numbers. The branch changes only the app group and the backup's file name there
- [ ] The app builds, and the tests pass
- [ ] Home Screen, light, dark and tinted, and the name's length on the smallest iPhone
- [ ] A layered `.icon`
- [ ] Needs an iPhone: does Siri understand "Bütçem Evde ile kayıt ekle"?

### What remains of the old name

`node scripts/brand/name.mjs --list` prints this at any time.

| Where | What | Why it stays |
|---|---|---|
| `App/SipApp.swift`, `App/Intents/AddRecordIntent.swift`, `Widgets/SipWidgetsBundle.swift` | `SipApp`, `SipShortcuts`, `SipWidgetsBundle` | Types in the code; nobody sees them |
| `Shared/Widgets/SnapshotEntry.swift` | `sip:` | The link from a widget to a tab. iOS opens it, nobody reads it |
| String Catalog, `Strings/`, `Config/`, store pack | nothing | |
| `DESIGN.md`, `PRODUCT.md`, `CLAUDE.md` | "şıp" as the drop's sound, and the rule itself | The owner allowed the first |
| [ADR-0120](../architecture/adr/0120-name-butcem-evde.md), this record, the search, the store check | The old name, to say or test what was replaced | |
| The night log and the records finished before | "Şıp" | They tell what happened before the change |

The search leaves out what the owner said keeps its name and what no person sees: the repository's address, `Sip.xcodeproj`, the targets, `Sip.app` and the module `Sip` in tests and scripts. `docs/architecture/adr/0004-identifiers.md` keeps the old identifiers, because it records them.

## 7. Related Docs

- [Design system](../../DESIGN.md) · [Product](../../PRODUCT.md) · [Store pack](../../store/README.md) · [Morning page](../../MORNING.md)

## Backlinks
<!-- backlinks:start -->
- [Günaydın Mert](../../MORNING.md)
- [Documentation map](../README.md)
- [Brand drawings, the bowl and the drip](2026-12-30-brand-and-sound.md)
<!-- backlinks:end -->
