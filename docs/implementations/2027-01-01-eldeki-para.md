---
id: IMPL-2027-01-01-eldeki-para
title: Income reaches net worth through "Eldeki para"
status: in-progress
date: 2027-01-01
owner: Mert Efe Şensoy
related: [SRS, ADR-0019, ADR-0028, ADR-0017, ADR-0015]
---

# 2027-01-01 — Income reaches net worth through "Eldeki para"

**Status:** In progress
**Branch:** `agent/eldeki-para`

---

## 1. Problem / Motivation

Recorded income never reached net worth. The owner found it while testing the first TestFlight build and set the rule in [ADR-0019](../architecture/adr/0019-money-in-hand.md). What the rule leaves open is in [ADR-0028](../architecture/adr/0028-money-in-hand-the-open-questions.md), marked `proposed`.

**Plan**

1. **Core first,** because the Linux job compiles and tests it in minutes: the figure, net worth, "Para ekle", the sample, the backup key, restoring, the widgets' file. Tests with the owner's numbers.
2. **The app:** the row and the question on Özet, the two choices for an older file, the sentence below zero, the note after a Yatırım record, the forms' texts, the restore preview, the lake's words, the widgets' level.
3. **Pictures and audits** of every new state, at normal and at the largest text size.
4. **Words that are no longer true:** the privacy policy (what the widgets' file holds), the support page, the store text and pictures.
5. **Mutation checks** on the two places where a small mistake would be quiet: nothing against 0 in an older file, and the date up to which records count.
