---
id: ADR-0011
title: Exact decimals, and a small JSON reader of our own
status: proposed
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SRS, ADR-0015]
---

# ADR-0011: Exact decimals, and a small JSON reader of our own

## Context

[FR-NUM-001](../../srs/SRS.md#fr-num-001) asks for sums without rounding noise. `Decimal` gives that, but only if a number never passes through `Double` on its way in or out. Whether Foundation's JSON classes do that depends on the version, and iOS 17's can't be tested here: the runner has only iOS 27 simulators.

## Decision

- Every amount, price, quantity and rate is a `Decimal`. `Double` appears only as a height, an angle or a chart value.
- `JSONValue` reads and writes JSON and keeps each number as its text. `Decimal(exact:)` turns the text into a number: 38 digits, the rest rounded.
- A number of 10^18 or more is refused, so quantity × price × rate can't overflow. In a backup it becomes 0 and counts as repaired; in a form it is "too large".
- An average that doesn't end (8.000 ÷ 3) is stored with 15 significant digits. The web version's `Double` returns those unchanged.

## Consequences

- 0,1 + 0,2 is 0,3, and 14,6 stays 14,6 in the file.
- About 200 lines of JSON code are ours to keep. They don't depend on what a version of Foundation does with JSON. `Decimal` itself is still Foundation's.
- `let x: Decimal = 14.6` in Swift still goes through `Double`. Code and tests write `Decimal(exact: "14.6")`.

## Alternatives considered

- **`JSONDecoder` with `Decimal`.** Less code, but what iOS 17 does with 0.30000000000000004 can't be checked on this project.
- **Whole kuruş in an `Int`.** Quantities and prices need up to ten places.

## Backlinks
<!-- backlinks:start -->
- [Changelog](../../../CHANGELOG.md)
- [Architecture decision records](README.md)
- [MoneyCore, the rules without an interface](../../implementations/2026-12-30-moneycore.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
