---
id: IMPL-CI-PICTURES
title: Launch options, pictures, audits and the no-network check
status: draft
date: 2026-12-30
owner: Mert Efe Şensoy
related: [CI, ADR-0040, ADR-0041, ARCHITECTURE, TEST-STRATEGY]
---

# 2026-12-30 — Launch options, pictures, audits and the no-network check

**Status:** In progress
**Branch:** `agent/ci`

---

## 1. Problem / Motivation

Nobody here can run the app. Screens are judged from pictures that CI takes, so the pictures have to show the right screen, finished, or fail. [NFR-CI-001](../srs/SRS.md#nfr-ci-001), [NFR-A11Y-002](../srs/SRS.md#nfr-a11y-002), [NFR-A11Y-003](../srs/SRS.md#nfr-a11y-003), [FR-SEC-003](../srs/SRS.md#fr-sec-003).

## 2. What Changed

| File | Change |
|------|--------|
| `App/Debug/LaunchOptions.swift` | The tab and sheet names, and the launch arguments, read only in DEBUG builds. |
| `App/Debug/ScreenReady.swift` | `.ready(…)`, by which a screen says that it is up, and `.stillWhenAsked()`. |
| `AppTests/LaunchOptionsTests.swift` | Arguments are read, unknown names are errors, no two screens share a name. |
| `UITests/` | Opens any built screen, audits each page of it at two text sizes, tries the tab bar, and lists accepted findings in one file. |
| `scripts/ci/screens.mjs` | Finds the built screens in the code. |
| `scripts/ci/screens.sh` | Takes the pictures, among them the signature moment and the widgets. |
| `scripts/ci/home-screen.sh` | Puts the app on the first page of the Home Screen and takes its picture. |
| `scripts/ci/simulator.sh` | Finds a simulator by name, or makes it (the iPhone SE). |
| `scripts/ci/wait-for-app.sh` | Waits until this run's build has been uploaded. |
| `scripts/ci/contact-sheets.py` | One sheet per screen, an overview, and page-by-page sheets from the audits. |
| `scripts/ci/check-no-network.mjs` | Reads the source for anything that could reach the network. |
| `scripts/ci/check-release.sh` | Reads the finished release build for test code, networking and foreign libraries. |
| `.github/workflows/ci.yml` | Runs the checks above, the core's tests on a Mac, and the pictures in their own jobs on `macos-26` ([ADR-0041](../architecture/adr/0041-pictures-on-ios-26.md)). |

## 3. Implementation Approach

- **A screen names itself.** `.ready(.newRecord)` writes `yeni-kayit` once the view has appeared. The script deletes the file before each start and waits for that exact name, so the tab behind a sheet can't pass for the sheet. [ADR-0040](../architecture/adr/0040-pictures-wait-for-the-app.md) has the reasons.
- **One list.** The names are the enum's raw values, and "built" means that some view calls `.ready` with that case. Pictures, audits and the tab bar test all start from it.
- **The audit scrolls.** Apple's audit sees only what is on the display, so the test runs it, swipes, and runs it again until the picture stops changing, at most eight times.
- **Allowed modules, not forbidden ones.** The network check knows what may be imported. A framework nobody thought of fails like a third-party one.

## 5. Design Decisions

| Decision | Alternatives considered | Why this one |
|----------|------------------------|--------------|
| `LaunchOptions` exists in every build and is empty in release | `#if DEBUG` around the type | Callers stay free of `#if`; the release check proves that the reading code is gone |
| An unknown screen name stops the app | Open Özet | A picture of the wrong screen would be worse than none |
| One workflow for tests and pictures | A `pictures.yml` that builds again | A second build needs a second `xcode-27` machine, and those are what we wait for |
