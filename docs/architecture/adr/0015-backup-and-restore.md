---
id: ADR-0015
title: One backup format for three apps, read forgivingly, restored by merging
status: proposed
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SRS, ADR-0014]
---

# ADR-0015: One backup format for three apps, read forgivingly, restored by merging

## Context

The web version, the demo and this app read the same JSON file ([FR-BAK-001](../../srs/SRS.md#fr-bak-001)). The web version drops keys it doesn't know. The demo reads the first entry of `ay`; the web version reads the one whose id is `genel`. The demo replaces settings without a word when it restores.

## Decision

**Writing.** `surum` stays 1 and every old key keeps its meaning. Purchases go in one extra key on an asset, `lots`. Further goals are further entries of `ay`, after `genel`.

**Reading.** A damaged field gets a safe value and is counted. A record without a usable id gets one made from its contents, so opening a file twice adds nothing. Two different records with one id are both kept. A file that isn't a backup and one with another `surum` are different errors.

**Restoring.** `RestorePlan` first says what would happen; nothing is written until the person agrees.
- A record with the same id is replaced, a new one is added, nothing is deleted.
- A setting that was never entered in the file doesn't erase the one here. The main goal is taken as a whole.
- Settings can be left out.
- When the web version dropped the purchases and the holding is the same, the ones on the phone stay.
- The result is saved with one write.

## Consequences

- A trip through the web version loses the purchase rates, unless the file comes back to a phone that still has them.
- Restoring can't be used to go back to an earlier state exactly: later records stay.

## Alternatives considered

- **A new version number for the new keys.** Both other apps would refuse the file.
- **Replace everything on restore.** One wrong file would delete the ledger.
- **A random id for a record without one,** as in the demo. Restoring twice would double it.

## Backlinks
<!-- backlinks:start -->
- [Changelog](../../../CHANGELOG.md)
- [Günaydın Mert](../../../MORNING.md)
- [Architecture decision records](README.md)
- [The transactions as a table for a spreadsheet](../../implementations/2026-12-30-csv-table.md)
- [MoneyCore, the rules without an interface](../../implementations/2026-12-30-moneycore.md)
- [New records end a year ahead, old ones keep their date](../../implementations/2027-01-01-date-limit.md)
- [Income reaches net worth through "Eldeki para"](../../implementations/2027-01-01-eldeki-para.md)
- [TestFlight without a Mac, and one name for the source of the rules](../../implementations/2027-01-01-testflight.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
