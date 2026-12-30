---
id: ADR-0080
title: The lock opens on a phone that has no passcode
status: proposed
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SCREEN-SETTINGS, SRS]
---

# ADR-0080: The lock opens on a phone that has no passcode

## Context

[FR-SEC-002](../../srs/SRS.md#fr-sec-002) locks the app with Face ID, and the phone's passcode when that fails. The lock can't be turned on without a passcode. But a person can remove the passcode later, while the lock is on. iOS then has nobody to ask for, and answers every question with an error.

## Decision

When iOS says that the phone has no passcode, the app opens. The setting stays on, so the lock works again as soon as there is a passcode, and the widgets go on hiding amounts. In the settings the lock can then be turned off without a question.

Any other error, a cancelled question or a face that isn't recognised keep the app locked.

## Consequences

- Nobody is shut out of their own records. The app has no password of its own and no account that could let them back in.
- It opens no new way in: removing the passcode needs the passcode, and whoever knows it can open the app anyway.
- On a phone without a passcode the lock protects nothing. iOS doesn't encrypt files with a passcode there either.

## Alternatives considered

- **Stay locked until there is a passcode again.** Safe on paper, but the person sees a button that never works and may delete the app, and the records with it.
- **Turn the setting off by itself.** Then the lock is gone without a word when the passcode comes back.

