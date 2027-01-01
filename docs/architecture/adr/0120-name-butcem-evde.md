---
id: ADR-0120
title: The app is called Bütçem Evde, with new identifiers
status: accepted
date: 2026-12-30
owner: Mert Efe Şensoy
related: [ADR-0004, ADR-0121, ADR-0122]
---

# ADR-0120: The app is called Bütçem Evde, with new identifiers

Decided by the owner on 2026-12-30. It supersedes [ADR-0004](0004-identifiers.md) and the name "Şıp" in the build brief.

## Decision

**"Bütçem Evde" replaces "Şıp" everywhere a person can see it,** and is never written "Butcem Evde" there.

| What | Value |
|------|-------|
| Name under the icon, App Store title | Bütçem Evde |
| App Store subtitle | Gelir, gider, yatırım, hedef |
| App | `com.mertefesensoy.butcemevde` |
| Widgets | `com.mertefesensoy.butcemevde.widgets` |
| App group | `group.com.mertefesensoy.butcemevde` |

- **Wordmark:** lower case "bütçem evde" in Gabarito SemiBold, as outlines, standing on the waterline. The ü's two dots and the ç's cedilla are round drops of one size. On the lake the ç's drop is under the water, in `#7FD6D0`.
- **"Evde" has two meanings:** the budget of a home, and data that stays at home on the phone. The second is said once on the first page and once in the store text, only while there are no network calls and no account.
- **If "Bütçem Evde" is cut off on the smallest iPhone,** the label under the icon becomes "Bütçem", and only that label.

**What keeps the first name:** `MoneyCore`, the Xcode targets and types, the `sip:` link from a widget, and the backup's JSON keys. "Şıp" may stay as the name of the drop's sound.

**The repository** kept its first name, `sip`, until 1 January 2027. That day the owner had it renamed to `butcem-evde`; an address on GitHub can't hold ü or ç. Older documents link to the old address, and GitHub sends those links on as long as nobody on this account creates a new repository called `sip`.

## Consequences

- `scripts/brand/name.mjs` searches the repository for the old name and for the new one without its own letters. Every match that stays has a reason written there, and CI fails on any other.
- A test build with the old bundle id is another app to iOS: its records don't move over. Nothing has run on a real iPhone yet, so nobody loses any.
- A bundle id can't change after the first upload to App Store Connect. Nothing has been registered or uploaded.
- **Several apps called "Bütçem" and an "Ev Bütçem" exist.** Whether the name is free in App Store Connect, and whether it touches a trademark, the owner has to check before the first upload.
- The two sentences about data staying at home go if the app ever connects to anything. `scripts/ci/check-no-network.mjs` is the guard that would have to change first.

## Backlinks
<!-- backlinks:start -->
- [Changelog](../../../CHANGELOG.md)
- [Design system: Bütçem Evde](../../../DESIGN.md)
- [Günaydın Mert](../../../MORNING.md)
- [Bütçem Evde](../../../PRODUCT.md)
- [Bundle id com.mertefesensoy.sip and its app group](0004-identifiers.md)
- [Architecture decision records](README.md)
- [The name Bütçem Evde, the wallet icon, and Turkish only](../../implementations/2026-12-30-butcem-evde.md)
- [Store pack](../../../store/README.md)
<!-- backlinks:end -->
