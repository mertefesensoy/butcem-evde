---
id: ADR-0122
title: Turkish only
status: accepted
date: 2026-12-30
owner: Mert Efe Şensoy
related: [ADR-0002, ADR-0120, SRS]
---

# ADR-0122: Turkish only

Decided by the owner on 2026-12-30. It replaces "Turkish source, full English" in the build brief.

## Decision

- **The app, the store pack and the pictures are in Turkish only.** No English text ships, also not half of one.
- The String Catalog stays, and so does the separation of labels from stored words, so that another language can be added later.
- Code and technical documents stay in English. So do the notes for App Review, which only Apple reads.

## Consequences

- A phone in another language shows Turkish, with Turkish numbers and dates.
- `scripts/strings/build.mjs` fails on an English text, and `--drop-english` takes English out of a fragment that still has it. The store check fails on another language.
- `MoneyCore` keeps writing numbers and dates in English too, with its tests. The app doesn't use it.
- **To add a language later:** its code in `scripts/strings/build.mjs` and in `knownRegions` of `scripts/xcode/project.mjs`, its texts in `Strings/`, the store pack, and the pictures. The English that was already written is in the history, in `Strings/` at commit `05aece1`.
- A Turkish-only app doesn't need a Turkey-only store. Where it is sold is the owner's decision, in [MORNING.md](../../../MORNING.md).

## Backlinks
<!-- backlinks:start -->
- [Changelog](../../../CHANGELOG.md)
- [Design system: Bütçem Evde](../../../DESIGN.md)
- [Günaydın Mert](../../../MORNING.md)
- [Bütçem Evde](../../../PRODUCT.md)
- [Architecture decision records](README.md)
- [Design, the rules every screen shares](../../design/README.md)
- [The name Bütçem Evde, the wallet icon, and Turkish only](../../implementations/2026-12-30-butcem-evde.md)
- [Roadmap](../../roadmap/ROADMAP.md)
- [Store pack](../../../store/README.md)
<!-- backlinks:end -->
