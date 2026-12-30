---
id: IMPL-2026-12-30-attack-core
title: Attacking the core, and nine repairs
status: in-progress
date: 2026-12-30
owner: Mert Efe Şensoy
related: [IMPL-2026-12-30-moneycore]
---

# 2026-12-30: Attacking the core, and nine repairs

**Status:** Complete. Every defect was proven by a failing test first; `MoneyCore` is green on Linux and on the Mac.
**Branch:** `agent/attack-core`

---

## 1. Problem / Motivation

`MoneyCore` was tested by the agent who wrote it. An agent who built none of it tried to make it lose data, show a wrong figure or crash. Nine defects were found. Each has a test that failed on Linux before its fix.

## 2. What Changed

| File | Change |
|------|--------|
| `Exact.swift` | The limit of 18 whole digits is checked again after rounding, and the core may read its own sums with a higher one |
| `WidgetSnapshot.swift` | Reads figures of 10^18 and more, which are products and not typed numbers |
| `Asset.swift` | When a sale shrinks the purchases, the largest one takes the rounding remainder, not the last |
| `Holdings.swift` | A dollar rate below zero counts as missing |
| `Backup.swift` | Counts a purchase's damaged day and rate, refuses settings below zero, and keeps every record that shares an id or has none |
| `Words.swift` | Typed category names match in Turkish capitals too |
| `LedgerStore.swift` | An erase that fails puts the state back, so the original is still kept before the next save |
| `Tests/MoneyCoreTests/Attack*Tests.swift` | The failing tests, and broad ones for files, dates, numbers, assets and the widget's 62 days |

The Swift files are in `Packages/MoneyCore`.

## 3. Implementation Approach

1. **Red first.** The tests for the defects were pushed alone, and the Linux job showed each one failing. Every fix is its own commit after that.
2. **A second way to the same figure.** The broad tests compare with something that shares no code with the core: whole-number arithmetic, sums by hand, or the ledger itself for the widget.
3. **Made up, but the same every time.** `Dice` is a SplitMix64 generator with a fixed seed, so a failure can be repeated.

### Contracts worth knowing

| Function | In | Out | Holds |
|----------|----|-----|-------|
| `Decimal(exact:wholeDigits:)` | Text the core wrote, and a limit | A number, or nil | Internal. Everything typed still goes through the limit of 18 |
| `BackupReader.unique(_:)` | Records in file order | The records, each with its own id | An equal record with the same id counts once; no other record is dropped |
| `LedgerStore.eraseEverything()` | Nothing | An empty ledger on disk, or an error | After an error the ledger's file is unchanged and saving works as before. The copies of damaged files may already be gone |

## 4. Mathematical / Statistical Details

**A sale.** Lots q₁…qₙ with the sum Q become q′ᵢ = round(qᵢ · Q′ / Q). The rounding errors add up to a remainder r = Q′ − Σ q′ᵢ, which one lot has to take so that the lots add up to Q′ exactly. The last lot could be smaller than |r| and fall below zero, and the whole list of purchases was then dropped as damaged. The largest lot holds at least Q′/n, which is far more than r.

**The limit.** A number has at most 18 whole digits (ADR-0011). Its text is rounded to the 38 digits of a `Decimal`, and 999999999999999999.999… rounds up to 10^18, so the limit is checked before and after the rounding.

## 5. Design Decisions

| Decision | Alternatives considered | Why this one |
|----------|------------------------|--------------|
| The widget's file gets a higher limit | Raise the limit for all numbers | ADR-0011 sets it for what a person types |
| Equal records without an id are all kept | Count them once | Two equal coffees on one day are two; a record too many can be seen and deleted, a lost one can't |
| A rate below zero in a backup is not a setting | Keep it and show the assets as missing a rate | It would replace a good rate on the phone when the backup is restored |

**Open, for the owner:**

- A sum the app makes itself, for example adding to the goal, can still reach 10^18. The file then holds a number that is read back as zero and counted as a repair. It takes about 10^18 lira, and the fix would change ADR-0011.
- An erase removes the copies of damaged files before it empties the ledger, so an erase that fails halfway can leave the ledger without them. The other order would show an error with the ledger already empty.

## 6. Verification

- [x] The `MoneyCore (Linux)` job is green with every test
- [x] Each defect failed there first, except the slow opening of a file where thousands of records share one id: that code was replaced because its time grew with the square of the records
- [x] The same tests on Apple's Foundation: all 174 on the Mac ([run 52715070603](https://github.com/mertefesensoy/sip/actions/runs/52715070603))

## 7. Related Docs

- [MoneyCore, the rules without an interface](2026-12-30-moneycore.md)
- ADR-0011, exact numbers and our own JSON
