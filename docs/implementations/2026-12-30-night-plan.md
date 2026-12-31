---
id: IMPL-2026-12-30-night-plan
title: The night build, plan
status: in-progress
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SRS, ARCHITECTURE, ROADMAP, TEST-STRATEGY]
---

# 2026-12-30: The night build, plan

**Status:** Complete, except what [MORNING.md](../../MORNING.md#not-done) lists as not done.
**Branch:** `night`, one pull request into `main` by morning

---

## 1. Problem / Motivation

`demo/` is a SwiftUI budget app whose calculation rules are right and whose screens were never compiled against the iOS SDK. This plan turns it into **Şıp**, a finished iOS app, without changing what the rules mean. The owner chose, at 03:35 on 2026-12-30:

- the public repository `mertefesensoy/sip`
- everything in scope, including the Stretch items

Nothing else was asked or approved. Every later choice is an ADR with status `proposed`.

## 2. What Changed

Each piece of work writes its own record in this folder. Status is kept in the [night log](../status/NIGHT-LOG.md).

| Wave | Work | Owner of the files | Exit check |
|------|------|--------------------|------------|
| 1 Ground | Baseline build of the demo, before pictures, docs, SRS, Xcode project with every target stubbed, CI | Lead | Demo and skeleton both build on the iOS runner |
| 2 Foundations | `MoneyCore`; design tokens and a brief per screen; brand kit, icon and sound; CI and screenshots | Four agents | Golden numbers green; contrast green; icon accepted by `actool` |
| 3 Screens | Özet and Aylar; Yatırım, Borç and the bowl; Hedef, the lake and the moment; forms, settings, restore, lock | Four agents | Each screen builds, has tests and pictures |
| 4 Extensions | Widgets; App Intents and reminders; store pack | Three agents | Extension builds; privacy rules tested |
| 5 Break it | HIG review, critique and audit, `break-ui`, attacks on the core, copy in both languages | Agents who built none of it | Findings listed with evidence |
| 6 Fix and repeat | Fixes, then the lowest-scoring screen | All | [Test strategy §6](../testing/TEST-STRATEGY.md#6-when-a-screen-is-done) |

Stretch work (CSV export, inflation-adjusted return, iPad layout, in that order) starts only when every Must is green and reviewed.

## 3. Implementation Approach

- **One compile loop.** The development machine has no Swift, so every compile is a CI run. Agents push small branches; Linux checks `MoneyCore` in about two minutes, and one macOS job builds the app and runs its tests.
- **All targets exist from the start.** The Xcode project uses synchronized folders (project format 77), so adding a Swift file never touches `project.pbxproj`, and agents never conflict in it.
- **Text comes from fragments.** Each area owns one file in `Strings/`; `scripts/strings/build.mjs` builds the String Catalog from them. Agents never edit the catalog.
- **Green before merge.** An agent merges the current `night` into its branch and gets CI green on that commit. The lead then merges with `--no-ff`.

## 4. Mathematical / Statistical Details

The rules are in the [SRS](../srs/SRS.md#3-specific-requirements). The golden numbers for the sample ledger on 2026-12-29 are fixed by [FR-SUM-003](../srs/SRS.md#fr-sum-003).

## 5. Design Decisions

| Decision | Alternatives considered | Why this one |
|----------|------------------------|--------------|
| English names in code, Turkish keys in the backup file | Keep the Turkish code names | The brief asks for English code; the file format is a contract with the web version |
| A hand-written `project.pbxproj` with synchronized folders | XcodeGen or Tuist | No third-party build tool, and the file changes only when a target does |
| Screens are photographed by a UI test | `simctl launch` and a fixed sleep, as the demo's CI does | A test waits for the screen to be ready and can fail |

## 6. Verification

- [ ] `gh run list --branch night --limit 3` shows green runs. The newest is green ([53030831375](https://github.com/mertefesensoy/sip/actions/runs/53030831375)), and so is [52947197388](https://github.com/mertefesensoy/sip/actions/runs/52947197388). The one between them is red for one false alarm ([why](2026-12-30-ci-and-pictures.md)), and the two before the older green one are red for a fault in the app that is repaired ([why](2026-12-31-ayrintilar-opens-slowly.md)).
- [x] `node scripts/docs/check-docs.mjs` exits 0
- [x] Every Must in the SRS is `implemented` and has a test or a recorded check

## 7. Related Docs

- [Requirements](../srs/SRS.md) · [Architecture](../architecture/ARCHITECTURE.md) · [Roadmap](../roadmap/ROADMAP.md)

## Backlinks
<!-- backlinks:start -->
- [Documentation map](../README.md)
- [Brand drawings, the bowl and the drip](2026-12-30-brand-and-sound.md)
- [The unchanged demo on the iOS SDK](2026-12-30-demo-baseline.md)
- [Night log, 2026-12-30](../status/NIGHT-LOG.md)
- [Requirements traceability (generated)](../testing/TRACEABILITY.md)
<!-- backlinks:end -->
