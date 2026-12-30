---
id: ADR-0012
title: Shown numbers round half away from zero, and we write them ourselves
status: proposed
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SRS, ADR-0011]
---

# ADR-0012: Shown numbers round half away from zero, and we write them ourselves

## Context

The demo rounds whole lira half away from zero, but its kuruş and percentages go through a formatter that rounds half to even: 0,125 becomes 0,12 and 6,25% becomes %6,2. The web version shows 0,13 and %6,3. Both behaviours were measured. Formatting also has to follow the app's language, not the phone's region ([FR-NUM-005](../../srs/SRS.md#fr-num-005)).

## Decision

- One rule everywhere, half away from zero, as the web version does.
- `NumberFormat(language:)` puts the digits, separators and signs together itself.
- A percentage of progress never reads 100 before the goal is reached: 99,99% is shown as %99,9 ([FR-LAK-003](../../srs/SRS.md#fr-lak-003)).

## Consequences

- An exact half can read one step higher than in the demo. No golden number changes.
- The output doesn't depend on the system's language data, so an iOS update has no reason to change it. The tests run on Linux.

## Alternatives considered

- **Copy both of the demo's rules.** Nobody could explain why the same half goes up in one place and down in another.
- **`FormatStyle` with a fixed locale.** Its Turkish percent format depends on the system's language data.

## Backlinks
<!-- backlinks:start -->
- [Architecture decision records](README.md)
- [MoneyCore, the rules without an interface](../../implementations/2026-12-30-moneycore.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
