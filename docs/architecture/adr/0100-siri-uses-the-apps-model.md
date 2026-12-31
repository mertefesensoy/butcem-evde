---
id: ADR-0100
title: Siri and Shortcuts add records through the app's own model
status: proposed
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SRS, ADR-0016]
---

# ADR-0100: Siri and Shortcuts add records through the app's own model

## Context

[FR-INT-001](../../srs/SRS.md#fr-int-001) lets a record be added without opening the app. iOS runs the intent in the app's process, where the open app holds the ledger in memory and writes all of it on every change.

## Decision

- The intent calls the `AppModel` that the screens use, handed over by `AppDependencyManager`. It never writes the file itself.
- It needs an unlocked phone (`requiresAuthentication`), because the ledger can't be read while it is locked.
- The record goes into the person's own ledger. If the sample is open, it is closed first.
- Face ID isn't asked, even with the app's lock on: the intent only adds, and its answer repeats what the person just said.

## Consequences

- There is one writer, so no record can be lost between two.
- A phrase has to contain the app's name, and iOS allows no number inside a phrase. "Bütçem Evde ile Market ekle" works and Siri then asks "Kaç lira?". "250 lira market ekle" in one sentence works only as a shortcut that the person builds.
- Whether Siri understands "Bütçem Evde" needs an iPhone.

## Alternatives considered

- **Write the file from the intent and reload the app.** Two writers, and a race between them.
- **Open the app on a filled form.** Safe, but it is no longer adding without opening.

## Backlinks
<!-- backlinks:start -->
- [Architecture decision records](README.md)
- [Widgets, Siri and reminders](../../implementations/2026-12-30-widgets-siri-reminders.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
