---
id: ADR-0121
title: The app icon is the lake with a ₺ wallet in front
status: accepted
date: 2026-12-30
owner: Mert Efe Şensoy
related: [ADR-0120]
---

# ADR-0121: The app icon is the lake with a ₺ wallet in front

Decided by the owner on 2026-12-30. It replaces the icon of the build brief, which was the lake alone.

## Decision

- **The lake sits in an inner frame, and a wallet with a ₺ breaks out of its lower right corner.** The owner's drawing is `brand/source/icon-light.svg`, letter for letter.
- Dark and tinted are the same drawing in other colours. The table is in [DESIGN.md](../../../DESIGN.md#icon-and-wordmark).
- It is exported square and full-bleed; iOS rounds the corners. On the splash and in store pictures the wallet may cross the icon's real edge.
- A layered `.icon` has three layers: the frame, the lake scene, the wallet on top.
- **This lifts the rules "no wallet" and "no ₺" for the app icon and the store art only.** Inside the app the lake, the bowl, the colours, the signature moment and the sound stay as they are.

## Consequences

- The icon and the mark inside the app are two drawings now. Both come from `scripts/brand/build.mjs`, and its check covers both.
- **The icon ships as three PNGs, not as a layered `.icon`.** The three layers were built and tried in Xcode 27.2 ([run 52687018975](https://github.com/mertefesensoy/sip/actions/runs/52687018975)). `actool` took them without a warning, but the flat icon it makes from them for iOS 17 to 25 has a bright rim along the rounded edge, which isn't in the owner's drawing. Glass, shadow and highlights were off in the file. The layered version is in the history at `f65d8b9`.

## Backlinks
<!-- backlinks:start -->
- [Changelog](../../../CHANGELOG.md)
- [Design system: Bütçem Evde](../../../DESIGN.md)
- [Günaydın Mert](../../../MORNING.md)
- [Bütçem Evde](../../../PRODUCT.md)
- [Architecture decision records](README.md)
- [The name Bütçem Evde, the wallet icon, and Turkish only](../../implementations/2026-12-30-butcem-evde.md)
<!-- backlinks:end -->
