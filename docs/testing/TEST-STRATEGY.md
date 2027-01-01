---
id: TEST-STRATEGY
title: Test strategy
status: draft
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SRS, CI]
---

# Test strategy

## 1. Principles

1. **A test pins a requirement.** Each says which: `// covers: FR-NUM-002`. The result is in [Traceability](TRACEABILITY.md).
2. **A test isn't trusted until it has been seen to fail.** For a guard test, break the code it protects, watch it fail, restore the code, and write that down in the record.
3. **Pin first, then change.** The demo's own tests are kept. A fix that changes a number keeps the old test, adds a new one, and explains it in an ADR.
4. **Say what produced the evidence.** Every claim names the compiler, SDK and simulator. Nothing here has run on a real iPhone.

## 2. Levels

| Level | Tool | Runs on | What it is for |
|-------|------|---------|----------------|
| Rules | Swift Testing, `Packages/MoneyCore/Tests` | Linux and iOS | Numbers, calendar, ledger, backup, storage |
| App | Swift Testing, `AppTests` | iOS simulator | View models, texts, entitlements, the moment's timing |
| Interface | XCTest, `UITests` | iOS simulator | Journeys, accessibility audits, pictures of every screen |
| Static | Node scripts | Linux | Documents, texts, contrast, brand, project file |

## 3. Golden numbers

[FR-SUM-003](../srs/SRS.md#fr-sum-003) lists them. They are the demo's results, and the web version's.

### Files of earlier releases

[FR-STO-007](../srs/SRS.md#fr-sto-007): each release leaves a ledger file and a list of what it said about it, both written by its own code. `ReleaseFilesTests` opens all of them and compares every line, in the core on Linux and the Mac, and through the app's start in the simulator. How a release is added: [release checklist](../process/RELEASE.md).

## 4. What can't be tested here

Face ID, haptics, sound, notifications, file protection and Lock Screen widgets need a real iPhone. They stay "not verified on a device" until the owner's checklist is done.

## 5. Pictures

Every screen, on a small and a large iPhone, light and dark, in Turkish, and at the largest text size. Someone looks at each before it counts.

## 6. When a screen is done

An agent that didn't build it scores critique and audit at 16 of 20 or higher, the HIG review has no Critical finding, the motion review is clean, `break-ui` passes at the largest text size, and the lead has looked at its pictures from the final commit.

## Backlinks
<!-- backlinks:start -->
- [Contributing](../../CONTRIBUTING.md)
- [Documentation map](../README.md)
- [Launch options, pictures, audits and the no-network check](../implementations/2026-12-30-ci-and-pictures.md)
- [The night build, plan](../implementations/2026-12-30-night-plan.md)
- [Requirements traceability (generated)](TRACEABILITY.md)
<!-- backlinks:end -->
