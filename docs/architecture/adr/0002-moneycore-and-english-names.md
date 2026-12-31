---
id: ADR-0002
title: A UI-free MoneyCore package, English names, Turkish file format
status: accepted
date: 2026-12-30
owner: Mert Efe Şensoy
related: [ARCHITECTURE, SRS]
---

# ADR-0002: A UI-free MoneyCore package, English names, Turkish file format

## Context

The demo keeps its rules in `Cekirdek`, inside the app target, with Turkish names. The machine this is built on has no Swift, and Linux runners compile a plain package in two minutes where the app takes far longer.

## Decision

From the owner's build brief:

- The rules live in a Swift package, `MoneyCore`, that imports only Foundation.
- Code and documents are in English. The backup's JSON keys, and the Turkish words stored as values, stay as they are.
- Four targets: app, widget extension, tests, and the package. A fifth, for interface tests, takes the pictures.

## Consequences

- The rules are tested on Linux and again on the iOS simulator.
- The [record of MoneyCore](../../implementations/2026-12-30-moneycore.md#the-demos-names-and-ours) maps the demo's Turkish names to the new ones, so that either code can be read beside the other.

## Alternatives considered

- **Keep the Turkish names.** Closer to the demo, but the brief asks for English code.

## Backlinks
<!-- backlinks:start -->
- [Architecture decision records](README.md)
- [MoneyCore, the rules without an interface](../../implementations/2026-12-30-moneycore.md)
<!-- backlinks:end -->
