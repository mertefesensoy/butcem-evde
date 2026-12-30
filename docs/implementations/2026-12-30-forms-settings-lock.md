---
id: IMPL-2026-12-30-forms-settings-lock
title: Forms, settings, restore, the lock and the states
status: in-progress
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SCREEN-FORMS, SCREEN-SETTINGS, SCREEN-STATES, SRS]
---

# 2026-12-30: Forms, settings, restore, the lock and the states

**Status:** Plan
**Branch:** `agent/forms`

---

## 1. Problem / Motivation

The demo's forms read a number without showing what they understood, report every mistake in an alert, ask before each deletion and can't undo it. Its settings restore a backup without a preview. It has no lock, no cover in the app switcher and one alert for every storage problem.

Requirements: [FR-NUM-002](../srs/SRS.md#fr-num-002) to 004, [FR-TRX-001](../srs/SRS.md#fr-trx-001), 005 and 006, [FR-AST-002](../srs/SRS.md#fr-ast-002) to 004, [FR-STO-003](../srs/SRS.md#fr-sto-003) and 004, [FR-BAK-001](../srs/SRS.md#fr-bak-001) to 004, [FR-SEC-001](../srs/SRS.md#fr-sec-001) and 002, [FR-LAK-005](../srs/SRS.md#fr-lak-005).

## 2. Plan

1. `App/Forms`: the number field that shows the value it understood, one frame for every form, and the new-record form. Pushed first, because other screens open it.
2. The other forms: asset with its purchase rate, purchase, prices, debt, goal, target per asset.
3. `App/Restore`: the preview of a restore, and saving a backup.
4. `App/Lock`: the cover for the app switcher and the Face ID lock.
5. `App/States`: the pages for a file that can't be read, the save alert and the undo bar.
6. `App/Settings`.

Each stand-in in `App/Placeholders.swift` goes in the commit that adds the real part.

## 3. Implementation Approach

- **Drafts are plain values.** Each form edits a draft, an `Equatable` struct that holds `NumberField`s. A throwing function turns it into a change of the ledger, or names the first field that is wrong and why. The views stay thin and the rules can be tested without a screen.
- **No figure is calculated here.** Averages, instalments paid and what a restore would change are asked from `MoneyCore`.
- **The lock's rules are a small state machine** that knows nothing of UIKit or Face ID; who asks for Face ID is passed in.

## 7. Related Docs

- [Forms](../design/screens/forms.md)
- [Settings, restore, lock](../design/screens/settings-restore-lock.md)
- [States](../design/screens/states.md)
