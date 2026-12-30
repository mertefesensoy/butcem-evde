---
id: ADR-0001
title: A public repository, and the full scope including Stretch
status: accepted
date: 2026-12-30
owner: Mert Efe Şensoy
related: [ROADMAP]
---

# ADR-0001: A public repository, and the full scope including Stretch

## Context

Every iOS build needs a GitHub macOS runner. They are free for public repositories and cost $0.062 a minute for private ones. `mertefesensoy/sip` already existed, private, with only a README.

## Decision

The owner's answers on 2026-12-30 at about 03:34:

- **Repository:** public. The existing repository was switched from private to public, and the work builds on its first commit.
- **Scope:** everything, including Stretch.

## Consequences

- Builds are free, so every wave can be compiled, tested and photographed.
- The owner's father's code is visible to anyone, and making the repository private later doesn't take back copies.
- No licence is chosen, so nobody has permission to reuse the code. That question waits for the owner.
- Commits use the owner's GitHub noreply address, as his other repositories do, so no private address is published.

## Alternatives considered

- **Private, with a cap on minutes.** Offered; not chosen.
- **Local only.** Offered; not chosen. It would have meant no iOS build at all.

## Backlinks
<!-- backlinks:start -->
- [Architecture decision records](README.md)
<!-- backlinks:end -->
