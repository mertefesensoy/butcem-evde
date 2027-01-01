---
id: IMPL-2027-01-01-release-files
title: Every release opens the files of all earlier ones
status: in progress
date: 2027-01-01
owner: Mert Efe Şensoy
related: [SRS, ADR-0029, ADR-0016, ADR-0015, CI, RELEASE]
---

# 2027-01-01 — Every release opens the files of all earlier ones

**Status:** In progress
**Branch:** `agent/release-files`

---

## 1. Problem / Motivation

The owner's rule of 1 January 2027: "every released version must open the files of all earlier releases without losing or silently changing anything."

Until now nothing proved it. The tests open `sample-before-cash.json`, which a script made in the form of build 1. No file came from build 1 itself, and no step makes sure that the next release leaves one behind.

**Plan, written before the code**

1. One made-up ledger that uses everything a release can store, and a list of every record and total in it, as plain text.
2. A script builds the core of each release from its own commit, lets it save that ledger through its own `LedgerStore`, and lets it say the list.
3. A test lets today's core open every file and compares the list. Another one does it through the app's model.
4. CI writes the files again on every push and compares them, so a sample can't be edited by hand.
5. Requirement, decision record, release checklist, one line in `CLAUDE.md`.

Limits of the task: no change to the app. If today's code fails on build 1's file, that is reported to the owner and not repaired here.

## 2. What Changed

| File | Change |
|------|--------|
| `Packages/MoneyCore/Tests/MoneyCoreTests/ReleaseSample.swift` | The made-up ledger, and the list of every record and total in a ledger |
| `Packages/MoneyCore/Tests/MoneyCoreTests/ReleaseFilesTests.swift` | Opens every release's files in the core and compares |
| `AppTests/ReleaseFilesTests.swift` | The same through the app's start in the simulator |
| `Packages/MoneyCore/Tests/MoneyCoreTests/Fixtures/releases/` | `releases.txt`, and the files of build 1 and 1.0 |
| `scripts/releases/samples.sh`, `scripts/releases/main.swift` | Build each release's core from its commit and let it write its files |
| `.github/workflows/ci.yml` | The job "Files of earlier releases" |
| `docs/process/RELEASE.md` | The release checklist, which didn't exist as a document before |
| `store/SUBMIT.md` | Step 3 sends the owner to the checklist first |
| ADR-0029, SRS, `CLAUDE.md`, `CONTRIBUTING.md`, `CI.md`, test strategy, changelog, maps | The rule, where the next person will look |

No file of the app changed.

## 3. Implementation Approach

**Who writes the file.** `samples.sh <folder>` reads `releases.txt`. For each line it puts the core of that commit, `ReleaseSample.swift` and `main.swift` into a small package, builds it and runs it. The program saves the ledger through that version's `LedgerStore` on a real disk, opens it again, and stops if that isn't the same ledger. It runs twice, and both runs have to give the same bytes. The releases build side by side.

**What it writes.** `<name>.json` is the ledger file. `<name>.txt` has one line for each record and total, for example `on 2026-12-29: net worth = 2188631.8298148136`. 1.0 has two files: `sample`, where money in hand is below zero, and `not-chosen`, for somebody who came from build 1 and hasn't answered yet.

**What the tests demand**, for each file:

1. It opens, isn't taken for a new one, and nothing in it needs a repair.
2. Every line of the old list is said again, letter for letter. More lines are allowed.
3. Opening leaves the file's bytes alone.
4. After saving there is one file, which opens as the same ledger, with the same lines, and has every key and value of the old one.
5. As a backup it gives the same.
6. Where the old version didn't know money in hand, the app still asks, before and after saving.

**The sample checks itself.** A field that is always empty in the sample could be lost without anybody noticing. So a test takes each stored field out of the file once, and the comparison has to see it.

**Older versions lack parts of today's core.** What they lack stands behind a flag such as `BEFORE_CASH`, named in `releases.txt`.

## 4. Mathematical / Statistical Details

Totals are compared as exact decimals, without a tolerance. Shares and averages are quotients with up to 38 digits; the list rounds them to 8, because the last digits depend on the order of a calculation and nobody sees them.

The totals are asked for three days: the day of writing, 31 January 2027 (instalments on a 31st) and 29 February 2028 (a leap day, after future records have come due).

## 5. Design Decisions

| Decision | Alternatives considered | Why this one |
|----------|------------------------|--------------|
| The release's own code writes the sample, again on every push | A file made once and trusted | A sample that somebody edited, or made with newer code, would prove nothing |
| The old version's own list is the measure | Totals worked out by hand, or only comparing ledgers | It is what the person saw before the update |
| 1.0 is written by the branch until it is built | Wait for the release | The rule starts with 1.0, and the files can only be wrong before anybody has them |
| One Linux job of its own | A step in the MoneyCore job | It runs beside the tests, so a push takes no longer |

## 6. Verification

RESULTS

- [ ] After the App Store build: write its commit into `releases.txt` ([release checklist](../process/RELEASE.md)).

**What this doesn't show.** The files were written by build 1's code on Linux, not by the app on an iPhone. Encryption by iOS and the phone's own backup aren't part of it. The next internal build, installed over build 1 on the owner's iPhone, tests exactly that.

## 7. Related Docs

- [ADR-0029](../architecture/adr/0029-every-release-opens-older-files.md)
- [Release checklist](../process/RELEASE.md)
- [ADR-0019](../architecture/adr/0019-money-in-hand.md)
- [CI](../process/CI.md)
