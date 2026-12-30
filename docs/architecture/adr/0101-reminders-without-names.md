---
id: ADR-0101
title: One reminder for each day with instalments, without amounts or names
status: proposed
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SRS, SCREEN-SETTINGS]
---

# ADR-0101: One reminder for each day with instalments, without amounts or names

## Context

[FR-NTF-001](../../srs/SRS.md#fr-ntf-001) wants reminders that are off at first, come before the due day and show no amounts on the Lock Screen. iOS keeps at most 64 waiting notifications of an app.

## Decision

- One notification for each day with instalments: the date, and "3 taksitin günü."
- It comes at ten in the morning, on the day itself, one day before (at first) or three days before.
- The next 60 days with instalments are scheduled, and all of them again whenever the ledger, the settings or the day changes.
- Nothing is scheduled from the sample.

## Consequences

- A name such as "İhtiyaç kredisi" can't be read on a locked phone either.
- With more than 60 payment days ahead, the later ones are added when the app is opened.
- Whether they arrive needs an iPhone.

## Alternatives considered

- **One for each instalment, with its name.** Several at the same minute, and the 64 are used up sooner.
- **A time the person chooses.** One more setting for something the phone's own notification settings can soften.

## Backlinks
<!-- backlinks:start -->
- [Architecture decision records](README.md)
- [Widgets, Siri and reminders](../../implementations/2026-12-30-widgets-siri-reminders.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
