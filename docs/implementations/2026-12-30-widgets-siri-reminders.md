---
id: IMPL-2026-12-30-extensions
title: Widgets, Siri and reminders
status: in-progress
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SRS, ARCHITECTURE, SCREEN-WIDGETS, ADR-0017, ADR-0090, ADR-0100, ADR-0101]
---

# 2026-12-30: Widgets, Siri and reminders

**Status:** Complete. Built with Xcode 27.2 and tested on simulators with iOS 27.2 and 26.5; nothing ran on a real iPhone.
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
| `App/Debug/WidgetGallery.swift` | Every widget, open and locked, and at the largest text with 12.214.400 TL, for pictures (`-sheet araclar`, DEBUG only) |
| `App/Intents/AddRecordIntent.swift`, `App/AppShortcuts.xcstrings` | Adding a record from Shortcuts and Siri, and its phrases in both languages |
| `App/Reminders/Reminders.swift` | Which reminders there should be, and handing them to iOS |
| `App/SipApp.swift`, `App/RootView.swift` | The model for Siri, the reminders' schedule, a widget's link opens its tab |
| `WidgetSnapshot.swift`, `Debts.swift` in `MoneyCore` | What is still owed on a day; what several instalments add up to |
| `AppTests/WidgetEntryTests.swift`, `IntentTests.swift`, `ReminderTests.swift` | See Verification |

## 3. Implementation Approach

- **Widgets** have one entry for today, one for each day an instalment comes due, and a last one that asks to open the app when the snapshot's 62 days are over. Between those days nothing changes, so no other entry is needed.
- **The intent** calls the same `AppModel` as the screens (ADR-0100).
- **The kind follows from the category** unless someone chooses one. Siri asks only for the amount and the category, so with a fixed "Gider" the sentence "Bütçem Evde ile Maaş ekle" booked a salary as spending, and the answer didn't say so. An independent reviewer found it in the code on 30 December. A built-in category belongs to exactly one kind; for the person's own words it is the kind that most of their records with it have, and spending for a new word. The answer now begins with the kind: "Gelir: Maaş, 5.000 TL eklendi."
- **Reminders** are a value, `ReminderPlan`, computed from the ledger. When it differs from the last one, everything waiting is replaced.

## 4. Mathematical / Statistical Details

- Debt on a later day: what is owed after the snapshot's last day, plus every instalment after the asked day. Net worth is what is owned minus that.
- Spoken amounts arrive as `Double`. Their shortest decimal text is read as an exact number, so 0.1 stays 0.1.
- A reminder's day is the due day minus 0, 1 or 3 days. Days whose ten o'clock has passed are left out.
- A figure fits when its width at the largest size it may have, times the smallest scale, is at most the widget's inner width. The narrowest is 141 - 2 × 16 = 109 points (iPhone SE, zoomed display). `.title2` is 34 points at AX1, and "999.999.999.999 TL" is about 9 em wide: 9 × 34 × 0,3 = 92.
- The full Hedef page needs the bowl plus about 78 points at the normal text size; inside there are 126 on a 390 point wide iPhone and 116 on an iPhone SE. So the bowl may be 48 or 36 points instead of 64.

## 5. Design Decisions

See [ADR-0090](../architecture/adr/0090-what-a-locked-phone-shows.md), [ADR-0100](../architecture/adr/0100-siri-uses-the-apps-model.md) and [ADR-0101](../architecture/adr/0101-reminders-without-names.md). After the reviews:

| Decision | Instead of | Why |
|---|---|---|
| Figures grow up to AX1, sentences up to xLarge | AX3 as the limit everywhere | iOS gives widgets sizes up to AX5. A figure is limited by the width, so a larger one is only shrunk again; a word wider than the line is broken, not shrunk |
| "Uygulama kilidi gizliyor" while the app's lock is on | "Kilidi açınca görünür" for both | Unlocking the phone shows nothing then. "Uygulama kilidi açıkken" could be read as "unlocked" |
| "504.700 TL kaldı" whole or not at all | Cutting it off with dots | "504.700 TL…" reads like the amount saved |
| Taksitler: at accessibility sizes the amount under the name | Two columns | Beside the amount a letter or two of the name were left |

## 6. Verification

- Unit tests: the timeline's days, debt on a payment day, a spoken category, the sample left alone, one reminder a day, today's reminder, the limit.
- `WidgetTextTests`: every figure up to 999 billion, every word of a sentence and the smallest "kaldı" line fit 109 points; the hidden net worth names the lock that hides it.
- [x] The kind of a dictated record: `withoutAKindTheCategorySaysIt`, `aPersonsOwnCategoryHasTheKindItWasUsedFor` and `aChosenKindStays` in `IntentTests` ([run 52826399575](https://github.com/mertefesensoy/sip/actions/runs/52826399575)).
- [x] Pictures of the gallery (`araclar`), looked at in light and dark ([run 52715070603](https://github.com/mertefesensoy/sip/actions/runs/52715070603)): the right column and the last two rows of the left one are drawn at AX5 at the size of an iPhone SE. No figure ends in dots, no word is broken, and Hedef says "504.700 TL kaldı" at the normal size.
- **Needs an iPhone:** widgets on a real Home Screen and Lock Screen, Siri, a reminder arriving.

## 7. Related Docs

- [Widgets, the brief](../design/screens/widgets.md)
- [Settings, the reminders' switch](../design/screens/settings-restore-lock.md)

## Backlinks
<!-- backlinks:start -->
- [Fixes after the design review and the attack with extreme data](2026-12-30-review-fixes.md)
- [2026-12-31 — A widget and a reminder open their tab, also through the lock](2026-12-31-open-the-asked-tab.md)
- [Roadmap](../roadmap/ROADMAP.md)
- [Requirements traceability (generated)](../testing/TRACEABILITY.md)
<!-- backlinks:end -->
