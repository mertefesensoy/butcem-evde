---
id: IMPL-2026-12-30-brand-and-sound
title: Brand drawings, the bowl and the drip
status: in-progress
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SRS, ARCHITECTURE, ADR-0030, IMPL-2026-12-30-night-plan]
---

# 2026-12-30: Brand drawings, the bowl and the drip

**Status:** Complete. Built with Xcode 27.2 and tested on simulators with iOS 27.2 and 26.5; nothing ran on a real iPhone, and nobody has heard the sound.
**Branch:** `agent/brand`

---

## 1. Problem / Motivation

The brand kit arrived as seven SVG files and their pictures. The app needs the same drawings as SwiftUI shapes, one of them in moving parts for the signature moment, plus a gauge and a sound. Drawn twice by hand, they would drift apart ([NFR-BRD-001](../srs/SRS.md#nfr-brd-001)).

## 2. What Changed

| File | Change |
|------|--------|
| `scripts/brand/build.mjs` | Holds the geometry; writes and checks the SVGs, the Swift shapes, the layered icon and the icon pictures, and runs the sound's check |
| `scripts/brand/raster.mjs` | Draws flat shapes to pixels and reads and writes PNG, with Node alone |
| `Shared/Brand/BrandShapes.swift` | Generated: colours, the mark's parts, the wordmark, the bowl's proportions |
| `Shared/Brand/Bowl.swift` | The gauge ([FR-LAK-003](../srs/SRS.md#fr-lak-003)) |
| `Shared/Brand/WordmarkInLake.swift` | The wordmark standing on the lake, for a cover or a first screen |
| `scripts/sound/drip.mjs` | Synthesises, measures and checks the drip |
| `App/Sounds/drip.wav`, `App/Sounds/DropSound.swift` | The sound and its player ([FR-LAK-005](../srs/SRS.md#fr-lak-005)) |
| `App/AppIcon.icon` | Generated: the app icon in three flat layers |
| `AppTests/BrandTests.swift` | The bowl's level, the mark, the wordmark, the icon's name and the drip; keeps a picture of the drawings with the results |

**No file of the kit changed.** The script writes all seven SVGs byte for byte as they came, and the kit's pictures pass its pixel check.

## 3. Implementation Approach

**One geometry, three outputs.** `build.mjs` keeps every number once and spells it as SVG, as Swift and as pixels. Colours come from the front matter of [DESIGN.md](../../DESIGN.md). Without `--write` it compares and exits 1 on a difference; CI's Checks job runs it that way. Text files are compared byte for byte. Pictures are compared by pixel, because compressed PNG bytes differ between Node versions.

**The moment's parts** (`Brand.column`, `Brand.bead`, `Brand.ripples`) return a `Path` and are placed by the point where the column's axis meets the waterline, so they ride on a lake whose level moves. `unit` is the length of one grid step on screen. At rest they add up to the mark, and `BrandMark` is made of them.

**`Bowl(level:label:oneColour:)`** clamps the level to 0...1 and reads "not a number" as 0. The water's height comes from one pure function, `BowlWater.height(at:in:)`, which the drawing itself uses and the tests call. With a label the bowl is one VoiceOver element that reads the label and the percentage, written by `NumberFormat.progress`, so it never says 100 before a goal is done; without one it is hidden. In accented and vibrant widgets it turns one-colour by itself.

**`DropSound`** loads the file once, plays it through an ambient audio session, and does nothing when the setting `dropSound` is off. Never set means on ([ADR-0030](../architecture/adr/0030-the-drip.md)). `prepare()` goes before the drop falls, because waking the audio hardware takes time. `load()` is the part that only reads the file, so that a test can check the sound without the hardware.

## 4. Mathematical / Statistical Details

**Column at height h** (1 is the mark's own). With *x* from the axis and *y* from the waterline, in grid steps: *x′ = x·√h*, *y′ = y·h + 0.3·(1 − h)*. The foot, 0.3 steps under the waterline, stays there at every *h*.

**Bowl at level p.** On a grid of 100 the ring is 10 thick, so the inside has radius 40. The surface lies at *y = 90 − 80p*. The water is the part of a circle of radius 41 below that line, one step under the ring, so no gap shows. The kit's sample, 43,9%, gives *y* = 54.88, and its file says 54.9.

**The drip's pitch** rises by the same ratio in every millisecond: *f(t) = 420·(1500/420)^(t/70 ms)*, then stays at 1500 Hz. The phase is the integral of *f*, not *f·t*, which would overshoot. Loudness rises along half a cosine in 16 ms, falls by a factor e every 55 ms, and is brought to zero along half a cosine over the last 30 ms before 160 ms.

Measured from the finished 16-bit samples. "Highest pitch" comes from the time between zero crossings and means nothing for two voices at once.

| | Sketch | **Swell, chosen** | Two bubbles |
|---|---|---|---|
| Length, of which silent at the end | 170 ms, 10 ms | **170 ms, 10 ms** | 170 ms, 10 ms |
| Peak | −7.0 dBFS | **−7.0 dBFS** | −7.0 dBFS |
| First and last sample | 0, 0 | **0, 0** | 0, 0 |
| Half the peak, full peak | 2.6 ms, 4.0 ms | **8.2 ms, 15.9 ms** | 2.6 ms, 4.0 ms |
| Falls below −60 dBFS | 154 ms | **157 ms** | 151 ms |
| Highest pitch | 1500 Hz | **1500 Hz** | |
| Strongest frequency | 506 Hz | **1499 Hz** | 503 Hz |
| Energy above 800 Hz | 19% | **40%** | 21% |
| Energy above 6 kHz (a click) | under 0.01% | **under 0.01%** | under 0.01% |

`ffmpeg` gives the same peak for the chosen file (−7.0 dB, true peak −7.0 dBFS) and numpy the same shares (40.0% above 800 Hz).

**Picture check,** two rules. *Shape:* a pixel is far off when it differs by more than 48 of 255. The kit's icons have 0, 0 and 32 such pixels, all at edges; the limit is 36. Moving a part by half a pixel gives between 38 and 241. The kit's other pictures have rougher edges (up to 503) and a limit of 600. *Colour:* where the drawing is flat, with all eight neighbours the same, no channel may differ by more than 2. The kit is at 0, and at 1 in one picture. The first version had only the shape rule, and a colour could have changed by 48 levels without the icon following.

## 5. Design Decisions

| Decision | Alternatives considered | Why this one |
|----------|------------------------|--------------|
| Reproduce the kit's SVGs exactly, odd spellings included | Write tidier files | An empty diff proves that nothing approved has changed |
| Emit only moves, lines and curves for the shapes | `addArc` for the round tops | Its `clockwise` flag is mirrored in SwiftUI, and nobody here can look at the result |
| The column narrows while it is low, by √h | Scale the height alone, or both directions equally | Height alone leaves a flat stub; equal scaling leaves a spike. Compared in pictures |
| One-colour bowl: solid water and ring, clear above | Half-transparent water, or a gap inside the ring | Strongest edge at 20 pt, and full is a solid disc. Compared at 20, 28, 44 and 72 pt |
| No fill behind the water | The kit's white | White would be a solid disc in a tinted widget and a hole in dark mode |
| Darker water with Increase Contrast, `su` instead of `sig` | Always `sig` | `sig` on white is 1.7:1, `su` 3.9:1. The pinned colours stay for everyone else |
| A softer start for the drip | The plain sketch, or a second bubble | [ADR-0030](../architecture/adr/0030-the-drip.md) |

## 6. Verification

- [x] `node scripts/brand/build.mjs` and `node scripts/sound/drip.mjs` exit 0 here (Node 26) and in CI (Node 24)
- [x] The shapes in `BrandShapes.swift` match the kit. The paths were read back out of the Swift file, drawn in Chrome next to the kit's SVGs and looked at: the only differences are in the softening of edges
- [x] Mutation check. Each of these made the brand check exit 1, and restoring it made it exit 0:
  - an SVG edited by hand, or missing
  - the generated Swift edited by hand
  - the wrong picture as the dark app icon
  - a 13 by 7 pixel hole in the icon's bead, in both copies
  - the bead moved by 0.05 steps in the geometry
  - `derin` changed by one level in DESIGN.md (the SVGs and the Swift), and by 10 levels (the pictures too)
  - one byte of `drip.wav` changed
  - the sound 2 dB louder, longer than 0.2 s, without its last fade, or starting at full height
- [x] The app icon's light, dark and tinted pictures compile without a warning about them, Xcode 27.2, [run 52676676406](https://github.com/mertefesensoy/sip/actions/runs/52676676406). That job failed for another reason, a warning about stripping signed binaries
- [x] The Swift files compile without warnings ([run 52715070603](https://github.com/mertefesensoy/sip/actions/runs/52715070603))
- [x] The bowl looks right in the app and in the gallery of widgets, light and dark
- [ ] The same in a tinted widget and on a real Lock Screen
- [x] The layered `AppIcon.icon` of this record was never compiled. The icon and the wordmark were replaced the same day, and a layered version of the new icon was tried and dropped: [Bütçem Evde](2026-12-30-butcem-evde.md)
- [ ] Needs an iPhone: the drip can be heard and isn't annoying, the silent switch mutes it, music keeps playing, and it lands with the haptic

## 7. Related Docs

- [Design system](../../DESIGN.md) · [Requirements](../srs/SRS.md) · [Architecture](../architecture/ARCHITECTURE.md) · [The night plan](2026-12-30-night-plan.md)

## Backlinks
<!-- backlinks:start -->
- [Documentation map](../README.md)
- [Roadmap](../roadmap/ROADMAP.md)
- [Requirements traceability (generated)](../testing/TRACEABILITY.md)
<!-- backlinks:end -->
