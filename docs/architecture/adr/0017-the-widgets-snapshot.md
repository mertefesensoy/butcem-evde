---
id: ADR-0017
title: Widgets get a small file that follows the calendar
status: proposed
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SRS, ADR-0016]
---

# ADR-0017: Widgets get a small file that follows the calendar

## Context

Widgets can't read the ledger ([FR-STO-002](../../srs/SRS.md#fr-sto-002)). They are also drawn on days when the app wasn't opened, and an instalment stops being a debt on its day.

## Decision

- After each save the app writes `widget.json` to the app group: the main goal, everything owned, what is owed, whether a dollar rate is missing, and the instalments of the next 62 days. No transactions, notes or assets. Since 1 January 2027 also money in hand and, for each of those 62 days, one sum of what the records dated ahead do to it ([ADR-0019](0019-money-in-hand.md)): a salary entered ahead counts on its day, as in the app.
- The widget asks it for a day: `netWorth(on:)` and `nextPayments(on:)` give what the app would show.
- With the app's lock on, the file holds no amount and no name: only the goal's percentage, the instalments' dates, and whether a goal is set, the ledger is empty or a dollar rate is missing.
- It is readable after the first unlock (`.completeUntilFirstUserAuthentication`), because widgets are drawn on a locked phone.
- The sample never reaches it.

## Consequences

- After 62 days without opening the app the debts no longer follow the calendar. `lastDay` lets the widget say so.
- With the lock off, the names and amounts of coming instalments are in a file that can be read while the phone is locked.

## Alternatives considered

- **Finished numbers for today.** Wrong from the first instalment on.
- **Let widgets read the ledger.** Every record would be readable on a locked phone.

## Backlinks
<!-- backlinks:start -->
- [Income reaches net worth through "Eldeki para"](0019-money-in-hand.md)
- [Architecture decision records](README.md)
- [MoneyCore, the rules without an interface](../../implementations/2026-12-30-moneycore.md)
- [Income reaches net worth through "Eldeki para"](../../implementations/2027-01-01-eldeki-para.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
