---
id: ADR-0027
title: Aylar has a search over all records
status: proposed
date: 2026-12-31
owner: Mert Efe Şensoy
related: [ADR-0025, SCREEN-AYLAR, SRS]
---

# ADR-0027: Aylar has a search over all records

## Context

The way to one record led through its month and its category. A person who remembers "that 910 lira" had to open one month after the other. An independent reviewer named the missing search as what costs Aylar most. Mert's brief doesn't ask for a search; it asks to keep improving the screen with the lowest score.

## Decision

- **iOS's own search field stands on Aylar,** always in sight, because a hidden one isn't found.
- **It searches category, note, day, month, year and amount** of every record, and nothing else: assets and debts are short lists on tabs of their own.
- **The records that were found take the place of the months,** newest first, with their date. They can be edited, copied and deleted there as on a month's page.
- **No sum over the results.** They can mix income, spending and transfers, and a sum of those would be a wrong number.
- **Nothing typed is kept.** There is no history of searches.

## Consequences

- The months begin about one row lower on the page.
- It can be taken out again without touching any data: it reads the records and stores nothing.

## Alternatives considered

| Alternative | Why not |
|---|---|
| A search on Özet, or a tab of its own | Özet is one look at the whole; a sixth tab is one too many. |
| Filters for kind and period | More controls for the same question. Typing "market kasım" does it. |
| Leaving it out | The most reversible choice, but Aylar is one of the two weakest screens for this reason. |

## Backlinks
<!-- backlinks:start -->
- [Günaydın Mert](../../../MORNING.md)
- [Architecture decision records](README.md)
- [Aylar, the months](../../design/screens/aylar.md)
- [2026-12-31 — Searching the records on Aylar](../../implementations/2026-12-31-search-records.md)
<!-- backlinks:end -->
