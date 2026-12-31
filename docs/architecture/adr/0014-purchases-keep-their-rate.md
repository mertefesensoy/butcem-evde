---
id: ADR-0014
title: Every purchase keeps its own rate, and an unknown rate is said, not guessed
status: proposed
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SRS, ADR-0015]
---

# ADR-0014: Every purchase keeps its own rate, and an unknown rate is said, not guessed

## Context

The demo converts a dollar asset's cost at today's rate, so the gain from the exchange rate never shows. [FR-AST-002](../../srs/SRS.md#fr-ast-002) and [FR-AST-003](../../srs/SRS.md#fr-ast-003) ask for the rate of the day of purchase. Old backups don't have one.

## Decision

- An asset holds its purchases as `Lot`s: day, quantity, unit price, rate. Lira cost is the sum of quantity × unit price × rate.
- **One unknown rate makes the asset's lira cost unknown.** Its value and its gain in dollars are still shown. The whole asset, its dividends included, is left out of the lira return, and the total says that it is partial.
- Without today's rate the lira gain is unknown too. Otherwise the asset would look like a total loss.
- What cost nothing needs no rate. Dividends are converted at today's rate.
- Editing: nothing about the holding changed keeps the lots; a smaller quantity shrinks every lot by the same share; anything else becomes one lot with the typed rate, or with none.
- Lots that don't add up to the asset's quantity and average cost are dropped, because the file was edited elsewhere.

## Consequences

- The sample's portfolio return stays 25.100. Its dollar coin, outside the portfolio, shows a loss of 180 dollars and a gain of 1.440 lira.
- After restoring an old backup, dollar assets say that the rate is missing until the person enters it.
- Selling is recorded as a smaller quantity, as in the demo. There is no first-in-first-out calculation and no tax figure.

## Alternatives considered

- **Fill in a missing rate** from the date or from today. A guess would look like a fact.
- **One average rate per asset.** It can't tell which purchase lacks a rate.

## Backlinks
<!-- backlinks:start -->
- [Changelog](../../../CHANGELOG.md)
- [Günaydın Mert](../../../MORNING.md)
- [Architecture decision records](README.md)
- [MoneyCore, the rules without an interface](../../implementations/2026-12-30-moneycore.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
