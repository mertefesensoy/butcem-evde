---
id: IMPL-2026-12-30-demo-baseline
title: The unchanged demo on the iOS SDK
status: implemented
date: 2026-12-30
owner: Mert Efe Şensoy
related: [IMPL-2026-12-30-night-plan, CI]
---

# 2026-12-30: The unchanged demo on the iOS SDK

**Status:** Complete
**Branch:** `night`

---

## 1. Problem / Motivation

The demo's screens had never been compiled with the real iOS SDK, its Xcode project was written by hand, and its CI had never run. Before changing anything, we needed to know what it does as it is.

## 2. What Changed

| File | Change |
|------|--------|
| `.github/workflows/baseline.yml` | Builds, tests and photographs `demo/` without touching it |
| `scripts/ci/pictures.sh` | Takes a picture once two in a row are identical |
| `docs/pictures/before/` | The pictures |

Nothing in `demo/` changed.

## 3. Implementation Approach

The core and its tests are copied into a throwaway Swift package and run on Linux. The app is compiled on `xcode-27` before any simulator starts, then photographed with its own launch arguments (`-ornek 1 -sekme 0` to `4`), then tested.

## 5. Design Decisions

| Decision | Alternatives considered | Why this one |
|----------|------------------------|--------------|
| Xcode 27.2 and the iOS 27.2 simulator | The image's default, 27.1 with iOS 27.0 | The 27.0 runtime can hang on this image ([CI](../process/CI.md)) |
| One small iPhone | Small and large | The machines are overloaded and scarce; one set is enough to compare |

## 6. Verification

- [x] [Run 52649346059](https://github.com/mertefesensoy/sip/actions/runs/52649346059): `TEST BUILD SUCCEEDED` with no errors and no warnings about the code. Xcode 27.2, iOS 27.2 SDK.
- [x] iPhone 17e simulator, iOS 27.2: 11 tests, 0 failures, 1 skipped. The skipped one (`testWebYedekDosyasi`) needs a backup file from the web version, which nobody supplied.
- [x] Linux, Swift 6.3: the same core tests pass.
- [x] All ten pictures looked at: five tabs, light and dark. They show net worth 214.400, portfolio 188.200, return +25.100, debt 70.100, goal %43,9 with 504.700 left, December income 84.500 and spending 53.560.

![The demo's five tabs, light and dark](../pictures/before/demo-iphone-17e.jpg)

## 7. Related Docs

- [Plan](2026-12-30-night-plan.md) · [CI](../process/CI.md)

## Backlinks
<!-- backlinks:start -->
- [Documentation map](../README.md)
- [Roadmap](../roadmap/ROADMAP.md)
<!-- backlinks:end -->
