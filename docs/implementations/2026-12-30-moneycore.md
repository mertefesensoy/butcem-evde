---
id: IMPL-2026-12-30-moneycore
title: MoneyCore, the rules without an interface
status: in-progress
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SRS, ARCHITECTURE, ADR-0002]
---

# 2026-12-30: MoneyCore, the rules without an interface

**Status:** Plan
**Branch:** `agent/core`

---

## 1. Problem / Motivation

The demo's rules are right, but its core has six defects that the owner found by reading it: a dollar asset's cost at today's rate, `12.345` read as twelve thousand, money in `Double`, labels that are also the stored words, a restore without a preview, and a data file without a protection class. The screens need a core without them, and four agents will build on its public API tonight.

## 2. What Changed

| File | Change |
|------|--------|
| `Packages/DemoDefects` | Proves the six defects against the demo's untouched files |
| `Packages/MoneyCore` | The rules, in English names, on exact decimals |

## 3. Implementation Approach

In this order, each step compiled and tested on Linux before the next one:

1. **Prove the defects.** `Packages/DemoDefects` compiles the demo's own files through a symlink. Each test states the right behaviour inside `withKnownIssue`, so it passes only while the demo is wrong.
2. **The API the screens need:** `Day`, `Month`, the ledger's types, the calculations, the sample ledger, `NumberInput`, `NumberFormat`, the demo's tests ported, the golden numbers.
3. **The file format:** a JSON reader and writer that keep numbers as text until they are `Decimal`, the forgiving backup reader that counts its repairs, purchase lots in one extra key, extra goals in `ay`, and a restore plan with a preview.
4. **Storage:** `LedgerStore` behind a small file protocol, the widget snapshot, undo.
5. **Water levels,** then mutation checks, decision records and this document.

Today is always a parameter. The core never reads the clock.

## 4. Mathematical / Statistical Details

Written when the code is.

## 5. Design Decisions

Recorded as ADR-0010 to ADR-0019, all `proposed`.

## 6. Verification

- [ ] `swift test --package-path Packages/MoneyCore` is green on Linux, golden numbers included
- [ ] `swift test --package-path Packages/DemoDefects` is green, which means the demo still has its six defects
- [ ] Each guard test has been seen to fail

## 7. Related Docs

- [SRS](../srs/SRS.md)
- [Architecture](../architecture/ARCHITECTURE.md)
- [ADR-0002](../architecture/adr/0002-moneycore-and-english-names.md)
