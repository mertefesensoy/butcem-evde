---
id: ARCHITECTURE
title: Architecture
status: draft
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SRS, ADR-0002, ADR-0003]
---

# Architecture

## 1. The parts

| Part | Folder | Knows about | Never does |
|------|--------|-------------|------------|
| `MoneyCore` | `Packages/MoneyCore` | Numbers, calendar, ledger, backup format, storage, the water's levels | Import SwiftUI, hold a text shown on screen as a label, read the clock by itself |
| App | `App` | Screens, forms, settings, lock, App Intents, reminders | Calculate a figure; it asks `MoneyCore` |
| Shared | `Shared` | What the app and the widgets both draw: colours, brand shapes, the bowl, texts | Write the ledger |
| Widgets | `Widgets` | The snapshot file | Read the ledger |

```
typed text ─▶ NumberInput ─▶ form ─▶ AppModel.change ─▶ LedgerStore (atomic write) ─▶ screen
                                             └─▶ snapshot in the app group ─▶ widgets
```

## 2. Rules

1. **One writer.** Only the app process writes the ledger. App Intents run in the app, not in an extension. Widgets read a snapshot.
2. **Write first, then show** ([FR-STO-001](../srs/SRS.md#fr-sto-001)). A failed write leaves the screen as it was and says why.
3. **Today is a parameter.** Every calculation that depends on the date takes it as an argument, so tests and pictures can fix it.
4. **Stored words are not labels** ([FR-BAK-003](../srs/SRS.md#fr-bak-003)). Enum raw values are the Turkish words in the backup; labels come from the String Catalog.
5. **Exact numbers** ([FR-NUM-001](../srs/SRS.md#fr-num-001)). `Decimal` everywhere; `Double` only for a level or an angle on screen.

## 3. How screens fit together

- `SipApp` creates the one `AppModel`; every screen reads it from the environment.
- `RootView` shows the tabs, `LoadingScreen` until the file has been read for the first time ([ADR-0018](adr/0018-the-first-reading.md)), or `LoadProblemScreen` when it can't be read, and presents every form.
- A screen opens a form with `@Environment(\.openForm)`: `openForm(.newRecord(.spending))`. The routes are in `App/Navigation/FormRoute.swift`; `FormSheet` draws them. "Para ekle" is the exception: it sits on the lake, so Hedef shows it.

## 4. Launch arguments for tests and pictures

DEBUG builds read these; a release build ignores them.

| Argument | Meaning |
|----------|---------|
| `-sample 1` | Open with the sample ledger, never written to disk |
| `-today 2026-12-29` | Use this day instead of the clock |
| `-tab ozet` | Open on this tab: `ozet`, `aylar`, `yatirim`, `hedef`, `borc` |
| `-sheet <name>` | Open this form or sheet; the names are listed in `App/Debug/LaunchOptions.swift` |
| `-plain 1` | The sample without its notice, for the App Store pictures |
| `-moment 380` | Hold the signature moment as it is this many milliseconds after the tap |
| `-still 1` | No animation, for steady pictures |
| `-nokeyboard 1` | Forms open with the keyboard closed, for the audits only |

When a screen has finished laying out, it exposes the accessibility identifier `ready`.

## Backlinks
<!-- backlinks:start -->
- [Documentation map](../README.md)
- [Brand drawings, the bowl and the drip](../implementations/2026-12-30-brand-and-sound.md)
- [MoneyCore, the rules without an interface](../implementations/2026-12-30-moneycore.md)
- [The night build, plan](../implementations/2026-12-30-night-plan.md)
- [Requirements traceability (generated)](../testing/TRACEABILITY.md)
<!-- backlinks:end -->
