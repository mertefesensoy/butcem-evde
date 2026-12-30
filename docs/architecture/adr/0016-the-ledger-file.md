---
id: ADR-0016
title: The ledger file is never overwritten unless it was read
status: proposed
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SRS, ADR-0015]
---

# ADR-0016: The ledger file is never overwritten unless it was read

## Context

[FR-STO-001](../../srs/SRS.md#fr-sto-001) to [003](../../srs/SRS.md#fr-sto-003): a change is on the disk before it is shown, an unreadable file stays as it is, and a locked phone isn't a damaged file. The demo also refuses to overwrite an unreadable file, but it can't say why it was unreadable.

## Decision

- The ledger is one file, `ledger.json` in Application Support, in the backup's format, replaced atomically, readable only while the phone is unlocked (`.complete`).
- `LedgerStore` saves only after a successful `load`. "No file" comes from the read error, and is checked once more before the first write.
- It tells apart: damaged, written by a newer version, locked, full, other.
- Our own file is read more strictly than a backup: a missing list or something that isn't a record means damaged. A damaged field is repaired, and the file as it was is kept beside it first.
- A damaged file is moved aside only when the person chooses to start over or to restore. It keeps its name with a date.
- "Delete everything" removes those copies too.

## Consequences

- On a phone that is locked at launch the app waits, and loads by itself after unlocking.
- Every change writes the whole file. For the sample's 128 transactions that is 13 kB.

## Alternatives considered

- **SwiftData or SQLite.** A second format beside the backup, and migrations, for a few thousand records.
- **Treat every read error as damage.** A locked phone would then offer to start over.

## Backlinks
<!-- backlinks:start -->
- [Changelog](../../../CHANGELOG.md)
- [Architecture decision records](README.md)
- [MoneyCore, the rules without an interface](../../implementations/2026-12-30-moneycore.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
