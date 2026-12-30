---
id: IMPL-2026-12-30-extensions
title: Widgets, Siri and reminders
status: in-progress
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SRS, ARCHITECTURE, SCREEN-WIDGETS, ADR-0017, ADR-0090, ADR-0100, ADR-0101]
---

# 2026-12-30: Widgets, Siri and reminders

**Status:** In progress
**Branch:** `agent/widgets`

---

## 1. Problem / Motivation

Three Should items: the goal, net worth and next instalments at a glance (FR-WID-001), a record without opening the app (FR-INT-001), and a word before an instalment is due (FR-NTF-001).

## 2. What Changed

| File | Change |
|------|--------|
| `Shared/Widgets/SnapshotEntry.swift` | Which days a widget is drawn for, its links and messages |
| `Shared/Widgets/GoalWidgetView.swift`, `NetWorthWidgetView.swift`, `PaymentsWidgetView.swift` | The three widgets' views |
| `Widgets/SipWidgetsBundle.swift` | The three widgets, reading the snapshot only |
| `App/Debug/WidgetGallery.swift` | Every widget, open and locked, for pictures (`-sheet araclar`, DEBUG only) |
| `App/Intents/AddRecordIntent.swift`, `App/AppShortcuts.xcstrings` | Adding a record from Shortcuts and Siri, and its phrases in both languages |
| `App/Reminders/Reminders.swift` | Which reminders there should be, and handing them to iOS |
| `App/SipApp.swift`, `App/RootView.swift` | The model for Siri, the reminders' schedule, a widget's link opens its tab |
| `WidgetSnapshot.swift`, `Debts.swift` in `MoneyCore` | What is still owed on a day; what several instalments add up to |
| `AppTests/WidgetEntryTests.swift`, `IntentTests.swift`, `ReminderTests.swift` | See Verification |

## 3. Implementation Approach

- **Widgets** have one entry for today, one for each day an instalment comes due, and a last one that asks to open the app when the snapshot's 62 days are over. Between those days nothing changes, so no other entry is needed.
- **The intent** calls the same `AppModel` as the screens (ADR-0100).
- **Reminders** are a value, `ReminderPlan`, computed from the ledger. When it differs from the last one, everything waiting is replaced.

## 4. Mathematical / Statistical Details

- Debt on a later day: what is owed after the snapshot's last day, plus every instalment after the asked day. Net worth is what is owned minus that.
- Spoken amounts arrive as `Double`. Their shortest decimal text is read as an exact number, so 0.1 stays 0.1.
- A reminder's day is the due day minus 0, 1 or 3 days. Days whose ten o'clock has passed are left out.

## 5. Design Decisions

See [ADR-0090](../architecture/adr/0090-what-a-locked-phone-shows.md), [ADR-0100](../architecture/adr/0100-siri-uses-the-apps-model.md) and [ADR-0101](../architecture/adr/0101-reminders-without-names.md).

## 6. Verification

- Unit tests: the timeline's days, debt on a payment day, a spoken category, the sample left alone, one reminder a day, today's reminder, the limit.
- Pictures of the gallery: to be looked at from CI.
- **Needs an iPhone:** widgets on a real Home Screen and Lock Screen, Siri, a reminder arriving.

## 7. Related Docs

- [Widgets, the brief](../design/screens/widgets.md)
- [Settings, the reminders' switch](../design/screens/settings-restore-lock.md)

## Backlinks
<!-- backlinks:start -->
- [Fixes after the design review and the attack with extreme data](2026-12-30-review-fixes.md)
- [Requirements traceability (generated)](../testing/TRACEABILITY.md)
<!-- backlinks:end -->
