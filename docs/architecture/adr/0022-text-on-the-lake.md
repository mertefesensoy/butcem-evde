---
id: ADR-0022
title: Text on a lake stays where it is and changes colour at the waterline
status: proposed
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SCREEN-HEDEF, SCREEN-OZET, SRS]
---

# ADR-0022: Text on a lake stays where it is and changes colour at the waterline

## Context

[FR-LAK-001](../../srs/SRS.md#fr-lak-001) puts numbers on a lake whose level can be anything from 0 to 100%. `derin` on the sky is 5.4:1 and white on the water 9.2:1; the other way round neither can be read. At the largest text size ([NFR-A11Y-003](../../srs/SRS.md#nfr-a11y-003)) the texts need more than one screen.

## Decision

- **Texts have fixed places.** The same content is drawn twice, in `derin` and over it in white clipped to the water, so a letter that the surface crosses is dark above it and white below.
- **0 is the top edge of the tab bar, 100% is the dotted line.** The water's height is its exact share of that distance.
- **At large text sizes the lake grows and scrolls with its content.** The level stays the same share of the taller lake. There is no second layout.
- **One exception: the card in Özet at the accessibility sizes** (added at 09:30 after the guideline review). A debt with a line through it looks crossed out, as if it were paid. The card's height is free, so there it grows until the surface runs through neither text (`ClearOfTheWaterline`). The lake in Hedef keeps the fixed places. Since 2026-12-31 the small widget uses it too: its debt is one line there, and when no place is clear of the surface, the debt is left out.
- Only the main numbers stand on the lake. Everything else is one step away under "Ayrıntılar".

## Consequences

- Every pair of text and background is known in advance, so CI can check it.
- When the lake scrolls, the line or the surface may be out of sight. The percentage comes first and says the same.
- The white copy has to be hidden from touch and VoiceOver.

## Alternatives considered

- **Move the texts away from the surface.** They would jump with every level, and at some levels there is no room.
- **A panel or glass behind the texts.** Hides the lake, and the brief wants glass only where the system draws it.
- **One colour that works on both.** None reaches 4.5:1 on both `sig` and `derin`: black is 12.4:1 and 2.3:1, white 1.7:1 and 9.2:1.
- **An ordinary list at large text sizes.** Simpler, but people who need large text would lose the lake.

## Backlinks
<!-- backlinks:start -->
- [Architecture decision records](README.md)
- [Design, the rules every screen shares](../../design/README.md)
- [Colours, the contrast check, shared parts and the screen briefs](../../implementations/2026-12-30-design-foundations.md)
- [Hedef, the lake and the signature moment](../../implementations/2026-12-30-goal-lake.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
