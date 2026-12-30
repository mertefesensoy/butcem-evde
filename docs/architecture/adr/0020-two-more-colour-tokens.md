---
id: ADR-0020
title: Our own secondary text colour, and a colour for text on göl
status: proposed
date: 2026-12-30
owner: Mert Efe Şensoy
related: [DESIGN-RULES, SRS]
---

# ADR-0020: Our own secondary text colour, and a colour for text on göl

## Context

[NFR-A11Y-001](../../srs/SRS.md#nfr-a11y-001) asks for 4.5:1 for text, in light and dark. [DESIGN.md](../../../DESIGN.md) leaves secondary text to iOS and doesn't say what stands on a filled göl button. Measured with `scripts/design/check-contrast.mjs`:

- iOS's secondary label is 3.44:1 on a white cell. It passes in dark.
- White on dark göl, which is what a prominent button draws, is 1.98:1.

The iOS values are the ones UIKit has resolved to since iOS 13. Apple publishes them as pictures only.

## Decision

Two tokens join the palette:

| Token | Light | Dark | Use |
|---|---|---|---|
| `ikincil` | `#636369` (Increase Contrast `#48484C`) | iOS's own, `#EBEBF5` at 60% (75%) | Every secondary text |
| `golUstu` | `#FFFFFF` | `#071F26` | Text and symbols on filled `gol` |

CI fails when a Swift file uses `.secondary`, `.tertiary` or a colour written as numbers, unless the line says why.

## Consequences

- Secondary text is a little darker than in Apple's own apps in light mode, and the same in dark.
- Section headers and footers, prompts and the description of a `ContentUnavailableView` need the token by hand; iOS draws them in its own colour otherwise. The CI check can't see one that was forgotten. The pictures and the accessibility audit can.
- Buttons that iOS fills by itself, such as "Kaydet" in a toolbar on iOS 26 and later, choose their own text colour. They need a look in the dark pictures.

## Alternatives considered

- **iOS's secondary colour everywhere.** Looks native, fails the requirement.
- **Secondary text in the primary colour, told apart by size only.** Passes, but rows with a name, a note and an amount lose their order.
- **A lighter göl for dark buttons with white text.** The owner's palette is pinned.

## Backlinks
<!-- backlinks:start -->
- [Design system: Bütçem Evde](../../../DESIGN.md)
- [Architecture decision records](README.md)
- [Design, the rules every screen shares](../../design/README.md)
- [Colours, the contrast check, shared parts and the screen briefs](../../implementations/2026-12-30-design-foundations.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
