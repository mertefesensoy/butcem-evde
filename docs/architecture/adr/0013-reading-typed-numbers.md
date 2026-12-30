---
id: ADR-0013
title: The keypad's own separator is trusted, anything else must have one meaning
status: proposed
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SRS]
---

# ADR-0013: The keypad's own separator is trusted, anything else must have one meaning

## Context

The demo reads "12.345" as twelve thousand three hundred and forty-five, always. On a keypad with a point the person typed twelve and a bit ([FR-NUM-002](../../srs/SRS.md#fr-num-002)). Pasted text can use either style.

## Decision

`NumberInput` knows the keypad's separator, from the phone's region.

1. That character once and no other separator: it marks the decimals. Always.
2. Otherwise the text is read both ways, with a comma and with a point as the decimal mark. One possible reading wins. Two different ones are an error that carries both numbers, so the form can ask.

| Typed | Keypad with "," | Keypad with "." |
|-------|-----------------|-----------------|
| `12,345` | twelve and a bit | error: twelve and a bit, or twelve thousand? |
| `12.345` | error, the same question | twelve and a bit |
| `1.234,56` or `1,234.56` | 1234.56 | 1234.56 |
| `1.234.567` | 1234567 | 1234567 |
| `12.5` | 12.5 | 12.5 |
| `0.234` | 0.234 | 0.234 |

A field that wasn't touched gives back the exact stored value ([FR-NUM-004](../../srs/SRS.md#fr-num-004)).

## Consequences

- No input is ever silently a thousand times too large.
- Pasting "1.234" on a comma keypad needs one more answer from the person.

## Alternatives considered

- **Remove every other separator as grouping.** That is the demo's defect, mirrored.
- **Refuse the other separator.** Pasting from a bank's page would then never work.

## Backlinks
<!-- backlinks:start -->
- [Changelog](../../../CHANGELOG.md)
- [Architecture decision records](README.md)
- [MoneyCore, the rules without an interface](../../implementations/2026-12-30-moneycore.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
