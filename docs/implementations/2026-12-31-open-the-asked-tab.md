---
id: IMPL-2026-12-31-ASKED-TAB
title: 2026-12-31 — A widget and a reminder open their tab, also through the lock
status: implemented
date: 2026-12-31
owner: Mert Efe Şensoy
related: [SRS, ADR-0101, IMPL-2026-12-30-extensions]
---

# 2026-12-31 — A widget and a reminder open their tab, also through the lock

**Status:** Implemented, not tried on an iPhone
**Branch:** `agent/open-tab`, cut from `agent/design-lift` (b67416e)

---

## 1. Problem / Motivation

Two things a person taps led nowhere in particular:

- **A reminder** said "3 taksitin ödeme günü." and then opened the app wherever it was, not on Borç.
- **A widget,** tapped while the app is locked and not running, opened the app on Özet. The tabs exist only after the lock opens, and the link had come before that.

Both were listed as open in the [reviews](../reviews/2026-12-30-reviews.md#not-done-and-why). An attempt on `agent/forms-small` compiled, but that branch mixes it with changes that were built differently since.

**Plan, 15:11**

1. The model remembers which tab was asked for, because it exists before the lock opens.
2. The link of a widget is read outside the lock. A tap on a reminder is heard by a delegate that the app sets while it starts, because iOS hands over the tap that started the app only then.
3. The tabs go there as soon as they exist, and forget the request.
4. A reminder that comes while the app is open is shown as a banner. Without a delegate iOS showed nothing.

## 2. What Changed

| File | Change |
|------|--------|
| `App/Model/AppModel.swift` | `askedTab`, and `follow(_:)`, which reads a widget's link |
| `App/Reminders/Reminders.swift` | `ReminderDelegate` |
| `App/SipApp.swift` | Sets the delegate, and reads links outside the lock |
| `App/RootView.swift` | Goes to the tab that was asked for |
| `AppTests/ReminderTests.swift` | The delegate is there, and links ask for the right tab |

## 3. Implementation Approach

`AppModel.askedTab` is a request, not a state: whoever shows the tabs answers it once and sets it back to nil. `RootView` looks at it when it appears and whenever it changes, so the order in which lock, records and link arrive doesn't matter. A link that isn't one of ours asks for nothing.

The lock is untouched. Nothing of the asked tab is drawn before it opens.

## 5. Design Decisions

| Decision | Alternatives considered | Why this one |
|----------|------------------------|--------------|
| An open form stays open, and the tab changes behind it | Close the form | Something typed could be lost |
| Every reminder opens Borç | The instalment itself | A reminder counts the instalments of a day; there can be several |

## 6. Verification

- [x] `AskedTabTests` in an iOS run ([run 53007219311](https://github.com/mertefesensoy/sip/actions/runs/53007219311))
- [ ] On an iPhone: tap a reminder and a widget, with the lock on and off, with the app closed and open. No simulator run shows this

## 7. Related Docs

- [Widgets, Siri and reminders](2026-12-30-widgets-siri-reminders.md)

## Backlinks
<!-- backlinks:start -->
- [Reviews of the first version](../reviews/2026-12-30-reviews.md)
<!-- backlinks:end -->
