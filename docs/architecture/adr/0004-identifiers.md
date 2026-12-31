---
id: ADR-0004
title: Bundle id com.mertefesensoy.sip and its app group
status: superseded
date: 2026-12-30
owner: Mert Efe Şensoy
related: [ADR-0003]
---

# ADR-0004: Bundle id `com.mertefesensoy.sip` and its app group

> Superseded by [ADR-0120](0120-name-butcem-evde.md) on the same day: the owner chose the name Bütçem Evde and `com.mertefesensoy.butcemevde`.

## Context

The demo used `com.example.butceyatirim`. A bundle id can be changed freely until the first upload to App Store Connect, and never after.

## Decision

| What | Value |
|------|-------|
| App | `com.mertefesensoy.sip` |
| Widgets | `com.mertefesensoy.sip.widgets` |
| App group | `group.com.mertefesensoy.sip` |

Nothing has been registered with Apple.

## Consequences

- **The owner confirms or replaces it before the first upload.** The values are in `scripts/xcode/project.mjs`, `Config/*.entitlements` and `MoneyCore.appGroup`.
- People never see a bundle id, so the plain "sip" in it doesn't break the brand rule.

## Alternatives considered

- **`com.bengisu.…`,** as Valentine Pomodoro uses: that is another person's name, on another product.

## Backlinks
<!-- backlinks:start -->
- [The app is called Bütçem Evde, with new identifiers](0120-name-butcem-evde.md)
- [Architecture decision records](README.md)
<!-- backlinks:end -->
