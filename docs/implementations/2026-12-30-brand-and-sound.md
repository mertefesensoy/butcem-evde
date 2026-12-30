---
id: IMPL-2026-12-30-brand-and-sound
title: Brand drawings, the bowl and the drip
status: in-progress
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SRS, ARCHITECTURE, IMPL-2026-12-30-night-plan]
---

# 2026-12-30: Brand drawings, the bowl and the drip

**Status:** Plan
**Branch:** `agent/brand`

---

## 1. Problem / Motivation

The brand kit arrived as seven SVG files and their pictures. The app needs the same drawings as SwiftUI shapes, one of them in moving parts for the signature moment, plus a gauge and a sound. Drawn twice by hand, they would drift apart ([NFR-BRD-001](../srs/SRS.md#nfr-brd-001)).

## 2. What Changed

Planned, in this order, because the screens wait for the first three:

1. `scripts/brand/build.mjs`: one geometry, which writes the kit's SVGs and `Shared/Brand/BrandShapes.swift`, and checks the icon pictures.
2. `Shared/Brand/Bowl.swift`: the gauge ([FR-LAK-003](../srs/SRS.md#fr-lak-003)).
3. A mutation check of the brand check.
4. `scripts/sound/drip.mjs` and `App/Sounds`: the drip and its player ([FR-LAK-005](../srs/SRS.md#fr-lak-005)).
5. A layered icon, once the project skeleton is proven on iOS. Two tries, then the pictures stay.

## 3. Implementation Approach

The kit's files are the reference. The script has to reproduce them byte for byte, so nothing the owner approved changes. The Swift file is read back and drawn next to them before anyone calls them the same.

## 6. Verification

- [ ] `node scripts/brand/build.mjs` exits 0, and exits 1 after each kind of deliberate damage
- [ ] The app compiles with the shapes, the bowl and the player (iOS job)
- [ ] Somebody has heard the drip on an iPhone (needs a device)

## 7. Related Docs

- [Design system](../../DESIGN.md) · [Requirements](../srs/SRS.md) · [The night plan](2026-12-30-night-plan.md)

## Backlinks
<!-- backlinks:start -->
- [Requirements traceability (generated)](../testing/TRACEABILITY.md)
<!-- backlinks:end -->
