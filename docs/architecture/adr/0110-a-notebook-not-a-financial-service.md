---
id: ADR-0110
title: The store page calls the app a notebook, not a financial service
status: proposed
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SRS]
---

# ADR-0110: The store page calls the app a notebook, not a financial service

## Context

Apple's guideline 3.2.1(viii) wants money management apps from the financial institution that performs the service, and 5.1.1(ix) wants apps in regulated fields from a legal entity, not an individual developer. The app would be published by a person.

## Decision

- The description and the [review notes](../../../store/review-notes.md) say what is true and can be checked: the person types every figure, the app connects to nothing, moves no money and gives no advice.
- The category stays Finance.
- The first submission is made by the owner as an individual.

## Consequences

- Apple can still refuse it. The notes hold one reply; after that, only a company account is left.
- The texts promise no network and no advice. A later version with live prices would have to change them.

## Alternatives considered

- **Another category, such as Productivity.** It wouldn't change what the app is, and it looks like hiding.
- **A company account from the start.** It needs a registered company, for a risk that may not come true.

## Backlinks
<!-- backlinks:start -->
- [Günaydın Mert](../../../MORNING.md)
- [Architecture decision records](README.md)
- [Store pack](../../implementations/2026-12-30-store-pack.md)
- [Store pack](../../../store/README.md)
<!-- backlinks:end -->
