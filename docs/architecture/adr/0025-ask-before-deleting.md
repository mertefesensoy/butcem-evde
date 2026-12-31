---
id: ADR-0025
title: The app asks before it deletes or replaces anything
status: proposed
date: 2026-12-31
owner: Mert Efe Şensoy
related: [ADR-0023, SCREEN-STATES, SRS]
---

# ADR-0025: The app asks before it deletes or replaces anything

Supersedes [ADR-0023](0023-delete-without-asking.md).

## Context

ADR-0023 let a deletion happen at once, because it can be undone. On 31 December 2026 Mert asked for "confirmation modules before destructive actions". That settles whether the app asks. How it asks, below, is a proposal.

## Decision

- **Deleting a record, an asset, a debt or a goal asks first,** from a swipe, a long press and the form alike. iOS's own confirmation dialog, on the row or button that was tapped.
- **The question names the thing:** "Market kaydı silinsin mi?", then its day and amount, or how many purchases or instalments go with it. The button says what it does, "Kaydı sil", so it is never one of two buttons called "Sil".
- **Undo stays** as it was: the bar for ten seconds, shaking and the three-finger swipe afterwards.
- **What replaces data and can't be undone asks too:** "Yükle" when the backup changes a record or a setting, and "Kaydet" on an asset when several recorded purchases become one. Both say "Bu geri alınamaz."
- **Nothing is asked when nothing is lost:** a restore that only adds, and closing the sample, whose notice already says that changes aren't kept.
- "Bütün verilerimi sil", "Boş başla" and leaving a changed form asked before and still do.

## Consequences

- One tap more for every deletion. A wrong swipe no longer deletes.
- The demo asked "Bu kayıt silinsin mi?" as well, so this is closer to it than ADR-0023 was.
- The swipe's button has no destructive role: with it iOS takes the row out of the list before the question is answered.
- The rows on Ayrıntılar ask "Bu silinsin mi?" until `App/Goal` passes them their names.

## Alternatives considered

| Alternative | Why not |
|---|---|
| Only undo, as before | Mert asked for the question. |
| Only the question, without undo | People tap such questions away without reading. The way back costs nothing and is there already. |
| An alert in the middle of the screen | Apple's guidelines ask for a confirmation dialog when the person started the action, and it stands beside what it is about. |
