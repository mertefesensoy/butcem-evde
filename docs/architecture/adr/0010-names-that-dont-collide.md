---
id: ADR-0010
title: Core types avoid the names SwiftUI and Foundation already use
status: proposed
date: 2026-12-30
owner: Mert Efe Şensoy
related: [ARCHITECTURE, ADR-0002]
---

# ADR-0010: Core types avoid the names SwiftUI and Foundation already use

## Context

The natural names for the ledger's types are `Transaction`, `Settings` and `Category`. SwiftUI has a `Transaction` and a `Settings`, and the ObjectiveC module has a `Category`. Every screen imports SwiftUI and `MoneyCore`, so each use would be ambiguous. Writing `MoneyCore.Transaction` doesn't help, because the package also has an `enum MoneyCore`, which hides the module's name.

## Decision

`LedgerTransaction`, `LedgerSettings` and `TransactionCategory`. The other types keep the short name: `Ledger`, `Asset`, `Lot`, `Debt`, `Goal`, `Day`, `Month`, `Currency`.

## Consequences

- Screens never have to say which type they mean.
- Three names are longer than the brief's.

## Alternatives considered

- **Rename `enum MoneyCore`,** so that the module's name works as a prefix. The prefix would still be needed at every use.
- **A typealias in the app.** Two names for one thing.

## Backlinks
<!-- backlinks:start -->
- [Architecture decision records](README.md)
- [MoneyCore, the rules without an interface](../../implementations/2026-12-30-moneycore.md)
<!-- backlinks:end -->
