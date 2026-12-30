---
id: ADR-0090
title: A locked phone hides widget amounts as far as iOS lets one extension do it
status: proposed
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SCREEN-WIDGETS, SRS, ADR-0017]
---

# ADR-0090: A locked phone hides widget amounts as far as iOS lets one extension do it

## Context

[FR-WID-001](../../srs/SRS.md#fr-wid-001) wants no amounts on a locked phone. iOS asks a widget to hide its private parts only if the person turned off access while locked, in Settings, Face ID & Passcode. With access allowed, a Home Screen widget in Today View or StandBy keeps its amounts. The other way, Data Protection on the extension, hides everything in it, so the Lock Screen bowl would go too.

## Decision

One extension. Three rules:

1. Lock Screen sizes never contain an amount or a name.
2. Home Screen sizes mark amounts and names private, and draw a layout without them when iOS asks.
3. While the app's own lock is on, the snapshot file has no amounts or names at all, so no widget can show them.

## Consequences

- Someone who wants amounts hidden everywhere turns on the app's lock, and that is certain.
- With the app's lock off and access allowed in iOS, amounts can be read in Today View on a locked phone. This falls short of the requirement's wording.
- The simulator can't show a locked phone; this needs an iPhone.

## Alternatives considered

- **A second extension with Data Protection for the Home Screen sizes.** It would meet the requirement in every case. It costs another target, another bundle id and another signing profile. It can be added later without changing the widgets.
- **Never show amounts in widgets.** Then the net worth widget has nothing to show.

## Backlinks
<!-- backlinks:start -->
- [Günaydın Mert](../../../MORNING.md)
- [Architecture decision records](README.md)
- [Widgets, Siri and reminders](../../implementations/2026-12-30-widgets-siri-reminders.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
