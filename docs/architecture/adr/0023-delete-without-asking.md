---
id: ADR-0023
title: Deleting a record doesn't ask, it can be undone
status: proposed
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SCREEN-STATES, SRS]
---

# ADR-0023: Deleting a record doesn't ask, it can be undone

## Context

The demo asks "Bu kayıt silinsin mi?" before every deletion and can't undo. [FR-STO-004](../../srs/SRS.md#fr-sto-004) adds undo and doesn't say whether the question stays.

## Decision

A record, an asset, a debt and a goal are deleted at once, and a bar with "Geri al" stays for ten seconds, or until the next change with VoiceOver or Switch Control on. **Only "Bütün verilerimi sil" asks,** because it is the only deletion that can't be undone.

## Consequences

- One tap less, and a way back after the deletion instead of a question before it.
- Undo is one step deep and gone after the app is closed. After that a backup is the only way back.
- This departs from the demo's behaviour, not from its calculations.

## Alternatives considered

- **Keep the question and add undo.** Two protections for one mistake; people learn to tap a question away.
- **Keep the question only for assets and debts,** which take longer to type again. One rule is easier to trust.

## Backlinks
<!-- backlinks:start -->
- [Günaydın Mert](../../../MORNING.md)
- [Architecture decision records](README.md)
- [Design, the rules every screen shares](../../design/README.md)
- [Colours, the contrast check, shared parts and the screen briefs](../../implementations/2026-12-30-design-foundations.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
