---
id: ADR-0024
title: The first version is portrait only
status: proposed
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SRS, SCREEN-HEDEF]
---

# ADR-0024: The first version is portrait only

## Context

The app has been portrait only since the first project file, and two reviews noted that no reason was written down. Apple's guidelines expect an iPhone app to work in both orientations where it makes sense; it is no ground for refusal. The demo was portrait only as well.

## Decision

Portrait only in 1.0 (`UISupportedInterfaceOrientations` in `scripts/xcode/project.mjs`).

## Consequences

- Hedef's lake keeps the height that makes its level readable. On its side an iPhone would leave it about 200 points (an estimate).
- Every picture and every audit covers one orientation, so what was checked is what ships.
- A person who has the phone in a holder on its side has to turn it. That is a real cost, so landscape for the four list screens comes with the iPad layout ([FR-PAD-001](../../srs/SRS.md#fr-pad-001)).

## Alternatives considered

- **Landscape everywhere.** The lake and the forms with a keypad would each need a second layout, and nobody has seen one.
- **Landscape for the lists only.** Changing tabs would turn the screen by itself.

## Backlinks
<!-- backlinks:start -->
- [Günaydın Mert](../../../MORNING.md)
- [Architecture decision records](README.md)
- [Reviews of the first version](../../reviews/2026-12-30-reviews.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
