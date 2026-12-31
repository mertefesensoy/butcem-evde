---
id: ADR-0023
title: Deleting a record doesn't ask, it can be undone
status: superseded by ADR-0025
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SCREEN-STATES, SRS]
---

# ADR-0023: Deleting a record doesn't ask, it can be undone

**Superseded on 31 December 2026 by [ADR-0025](0025-ask-before-deleting.md):** Mert asked for a question before every deletion. Undo works as described here.

## Context

The demo asks "Bu kayıt silinsin mi?" before every deletion and can't undo. [FR-STO-004](../../srs/SRS.md#fr-sto-004) adds undo and doesn't say whether the question stays.

## Decision

A record, an asset, a debt and a goal are deleted at once, and a bar with "Geri al" stays for ten seconds, or until the next change with VoiceOver or Switch Control on. **Only the bar has a time.** Every deletion since the app opened can still be undone afterwards, the last one first, by shaking the phone or with the three-finger swipe. **Only "Bütün verilerimi sil" asks,** because it is the only deletion that can't be undone.

The list is emptied when other records take the place of the present ones: after a restore, after "Bütün verilerimi sil", and when the sample opens or closes.

## Consequences

- One tap less, and a way back after the deletion instead of a question before it.
- Undo is gone after the app is closed. After that a backup is the only way back.
- An undo never overwrites anything. A main goal that was removed can't come back once a new one is typed.
- Shaking the phone isn't something people find by themselves. For most of them the ten seconds of the bar are the way back.
- This departs from the demo's behaviour, not from its calculations.

## Alternatives considered

- **One step, gone with the bar.** The first version. A second wrong swipe, any other change, or eleven seconds lost a record for good, without a question. Apple's guidelines ask for several steps too.
- **Keep the question and add undo.** Two protections for one mistake; people learn to tap a question away.
- **Keep the question only for assets and debts,** which take longer to type again. One rule is easier to trust.

## Backlinks
<!-- backlinks:start -->
- [Günaydın Mert](../../../MORNING.md)
- [The app asks before it deletes or replaces anything](0025-ask-before-deleting.md)
- [Architecture decision records](README.md)
- [Colours, the contrast check, shared parts and the screen briefs](../../implementations/2026-12-30-design-foundations.md)
- [Forms, settings, restore, the lock and the states](../../implementations/2026-12-30-forms-settings-lock.md)
- [2026-12-31 — The shore and the bead, a question before deleting, copying, and a skeleton](../../implementations/2026-12-31-shore-and-bead.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
