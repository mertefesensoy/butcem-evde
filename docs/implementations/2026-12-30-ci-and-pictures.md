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
| `scripts/ci/pages.sh` | Page-by-page sheets from a test result. |
| `scripts/ci/wait-for-app.sh` | Waits until this run's build has been uploaded. |
| `scripts/ci/contact-sheets.py` | One sheet per screen, an overview, and page-by-page sheets from the audits. |
| `scripts/ci/check-no-network.mjs` | Reads the source for anything that could reach the network. |
| `scripts/ci/check-release.sh` | Reads the finished release build for test code, networking and foreign libraries. |
| `.github/workflows/ci.yml` | Runs the checks above, the core's tests on a Mac, and the pictures in their own jobs on `macos-26` ([ADR-0041](../architecture/adr/0041-pictures-on-ios-26.md)). |

## 3. Implementation Approach

- **A screen names itself.** `.ready(.newRecord)` writes `yeni-kayit` once the view has appeared. The script deletes the file before each start and waits for that exact name, so the tab behind a sheet can't pass for the sheet. [ADR-0040](../architecture/adr/0040-pictures-wait-for-the-app.md) has the reasons.
- **One list.** The names are the enum's raw values, and "built" means that some view calls `.ready` with that case. Pictures, audits and the tab bar test all start from it.
- **The audit scrolls.** Apple's audit sees only what is on the display, so the test runs it, swipes, and runs it again until the picture stops changing, at most eight times.
- **An exception has to prove itself.** The audit reports contrast without an element where text lies under iOS's glass bars. The test reads the frames on the display first and accepts that finding only when such a text exists.
- **Allowed modules, not forbidden ones.** The network check knows what may be imported. A framework nobody thought of fails like a third-party one.

## 5. Design Decisions

| Decision | Alternatives considered | Why this one |
|----------|------------------------|--------------|
| `LaunchOptions` exists in every build and is empty in release | `#if DEBUG` around the type | Callers stay free of `#if`; the release check proves that the reading code is gone |
| An unknown screen name stops the app | Open Özet | A picture of the wrong screen would be worse than none |
| One workflow for tests and pictures | A `pictures.yml` that builds again | A second build needs a second `xcode-27` machine, and those are what we wait for |
| The Home Screen's own list of icons is edited | Swipe to the app's page | `simctl` can't swipe, and an interface test would need the iOS 27 machine |

## 6. Verification

Nothing here needs a physical device.

- [x] `node scripts/ci/check-no-network.mjs` passes. It is its own mutation check: every run plants 17 violations (a networking import, `URLSession`, a web address, a remote package, an iCloud entitlement and others) and fails if one gets through, or if one of 4 harmless samples is reported.
- [x] The blank screens that had passed as Hedef and Yatırım in run 52676557559 are called blank by the colour count, and the other eight tested pictures aren't.
- [x] `screens.sh` against a fake `simctl`: it takes every picture. When the app stops on one screen, it takes the others and fails. When the moment stands still, it fails.
- [x] `home-screen.sh` against a fake `simctl`: it fails when the app isn't on the page.
- [x] `wait-for-app.sh` against two real runs: it returns at once when the app is there, and fails at once when the job was cancelled.
- [x] Real pictures on iOS 27.2 ([run 52682546320](https://github.com/mertefesensoy/sip/actions/runs/52682546320), six screens) and on iOS 26.5 ([run 52682658358](https://github.com/mertefesensoy/sip/actions/runs/52682658358), five stand-ins). I looked at the overviews and, for iOS 27.2, at the sheet of every real screen: right screen, right look.
- [ ] The picture jobs of `ci.yml` on `macos-26`, all three devices.
- [ ] The Home Screen with the icon.
- [ ] The audits, and their time with every screen.
- [ ] `check-release.sh` on a real release build.

### What each job takes

| Job | Machine | Waited | Took |
|-----|---------|--------|------|
| The unchanged demo, 10 pictures (52649346059) | `xcode-27` | | 10 min 29 s |
| The same on iOS 26 (52676557559) | `macos-26` | | 10 min 19 s |
| 15 pictures of a finished app (52682658358) | `macos-26` | 4 s | 9 min 30 s: boot 2 min 8 s, pictures 5 min 6 s |
| 18 pictures inside the App job (52682546320) | `xcode-27` | | build 1 min 4 s, boot 3 min 31 s, pictures 9 min 45 s |

Both kinds of machine have a load of 200 to 480 while a simulator runs. The gain of `macos-26` is that it takes work off `xcode-27`.

## 7. Related Docs

- [Continuous integration](../process/CI.md)
- [ADR-0040](../architecture/adr/0040-pictures-wait-for-the-app.md) and [ADR-0041](../architecture/adr/0041-pictures-on-ios-26.md)
- [Test strategy](../testing/TEST-STRATEGY.md)

