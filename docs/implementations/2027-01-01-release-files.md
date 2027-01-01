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
