---
id: ADR-0029
title: Every release opens the files of all earlier ones
status: accepted
date: 2027-01-01
owner: Mert Efe Şensoy
related: [ADR-0015, ADR-0016, ADR-0019, SRS, RELEASE]
---

# ADR-0029: Every release opens the files of all earlier ones

## Context

The records are only on the person's iPhone. There is no server that could correct a bad update, and the App Store updates the app by itself. Somebody may also skip releases, or restore a backup that is years old.

## Decision

The owner's permanent rule of 1 January 2027, word for word:

> every released version must open the files of all earlier releases without losing or silently changing anything. For each release, keep a sample ledger file written by that version as a test fixture, and have CI open all of them and compare the records and totals. Start with build 1 and the 1.0 release. Add this to the release checklist.

How it is kept was chosen while building it, not by the owner:

| Part | Choice |
|------|--------|
| Which version wrote the file | CI takes the core from the release's commit, builds it, and lets its own `LedgerStore` save the sample. The bytes have to be those in the repository, on every push |
| What the totals are compared with | With what that release said itself. It writes a list of every record and total beside its file |
| What may differ | A newer version may say more. It may not say less, or something else |
| A release that isn't out yet | Its files are written by the branch's own code. Once it is built for the App Store, its commit is written down, and from then on its files never change |
| Which builds count | Every version in the App Store. A TestFlight build gets its own line when it writes something that no line has yet. Build 1 is there because the owner has records from it |

## Consequences

- A change of the file's form needs a new optional key, or a reader that understands both forms. A change of a calculation rule that would give old records another total needs the person's choice, as money in hand did ([ADR-0019](0019-money-in-hand.md)).
- A total can't be corrected quietly either. If a release calculated something wrongly, the correction is the owner's decision, in an ADR, with the old list kept beside the new one.
- The names that the sample uses from the core have to stay, or get a flag for older releases.
- It doesn't cover the other direction: an older version that opens a newer file refuses it or leaves keys out.

## Alternatives considered

- **Files made by a script.** They exist already (`sample-before-cash.json`), and show what we think build 1 wrote, not what it wrote.
- **A file from the owner's iPhone.** It would be the real thing, and it would put real finances into a public repository.
- **Only comparing the files after saving again.** That finds a lost record, but not a total that is calculated differently.
