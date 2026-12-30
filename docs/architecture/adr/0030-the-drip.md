---
id: ADR-0030
title: The drip starts softer than the sketch, and is on by default
status: proposed
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SRS, IMPL-2026-12-30-brand-and-sound]
---

# ADR-0030: The drip starts softer than the sketch, and is on by default

## Context

The brief sketches the drop's sound as a sine from 420 to 1500 Hz in 70 ms, silent by 160 ms, and asks for a setting ([FR-LAK-005](../../srs/SRS.md#fr-lak-005)). It doesn't give the loudness curve or the setting's starting value. Nobody could listen to anything on the night this was made, so the choice rests on measurements.

## Decision

- **The sketch's glide, unchanged, with a softer start and a slower fade:** 16 ms to full loudness, then down by a factor e every 55 ms.
- **On by default.** The silent switch mutes it, and it plays only when money goes into savings or a goal.

## Consequences

- 40% of the energy lies above 800 Hz, against 19% for the plain sketch. We assume that a phone's small speaker plays the lower part weakly; this wasn't measured on a phone.
- It reaches half its peak 8 ms after the drop lands, less than one frame on screen.
- **It has to be heard on an iPhone before release.** To change it, edit `VARIATIONS` or `CHOSEN` in `scripts/sound/drip.mjs` and run it with `--write`. `--all <folder>` writes all three variations to listen to.

## Alternatives considered

- **The plain sketch,** loudest after 4 ms. Most of its energy goes by below 800 Hz.
- **A second, higher bubble after 60 ms.** Livelier, but the idea is one drop.
- **Off by default.** Quieter still, but the sound is part of the one moment the app celebrates, and few people would find it.

## Backlinks
<!-- backlinks:start -->
- [Architecture decision records](README.md)
- [Brand drawings, the bowl and the drip](../../implementations/2026-12-30-brand-and-sound.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
