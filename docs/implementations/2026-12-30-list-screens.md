---
id: IMPL-2026-12-30-list-screens
title: Özet, Aylar, Yatırım and Borç
status: in-progress
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SRS, ARCHITECTURE, SCREEN-OZET, SCREEN-AYLAR, SCREEN-YATIRIM, SCREEN-BORC, ADR-0021, ADR-0022, ADR-0023]
---

# 2026-12-30: Özet, Aylar, Yatırım and Borç

**Status:** Complete. Built with Xcode 27.2 and tested on simulators with iOS 27.2 and 26.5; nothing ran on a real iPhone.
**Branch:** `agent/summary`

---

## 1. Problem / Motivation

Four of the five tabs were stand-ins. The demo's versions show every figure but mix rules with drawing, are Turkish only, and were never compiled for iOS. Requirements: FR-SUM-001 to FR-SUM-003, FR-LAK-002, FR-LAK-003, FR-TRX-002 to FR-TRX-004, FR-AST-001 to FR-AST-005, FR-DBT-001, FR-DBT-002, FR-STO-004.

## 2. What Changed

| File | Change |
|------|--------|
| `App/Summary/SummaryScreen.swift` | Özet's sections, and the first steps when there are no records |
| `App/Summary/NetWorthLake.swift` | The lake card: water is net worth, sky is debt |
| `App/Summary/TwelveMonthsChart.swift` | Income, spending and investing of twelve months |
| `App/Summary/YearComparison.swift` | The last two years |
| `App/Months/MonthsScreen.swift`, `MonthScreen.swift` | The months by year; a month with its figures, categories and records |
| `App/Investing/InvestingScreen.swift`, `HoldingRow.swift` | Portfolio, return, target, and each asset with its figures |
| `App/Debts/DebtsScreen.swift` | What is left, the plans with their bowls, what the card will take |
| `App/Navigation/TabParts.swift` | Sample notice, empty page, toolbar, delete and edit, the colour of a signed amount |
| `App/Navigation/FormRoute.swift` | A new record can carry a day, a new asset can start in the goal account |
| `Shared/Labels.swift` | What a person reads for each stored word, in the app's language |
| `UITests/MonthsTests.swift`, `InvestingTests.swift`, `AppTests/LabelTests.swift` | See Verification |

## 3. Implementation Approach

Each screen is a `List` that reads one overview from `MoneyCore` and writes it out. A view never adds, divides or rounds. Rows are the shared `AmountRow` and `GaugeRow`, which become columns at accessibility text sizes and are one VoiceOver element. A screen asks for a form with `openForm(route)` and doesn't know it.

## 4. Mathematical / Statistical Details

The rules are in [MoneyCore's record](2026-12-30-moneycore.md). Two things are decided here:

- **Colour of a signed amount:** an amount closer to zero than 0.5 lira is shown as "0 TL", so it gets neither green nor red.
- **Chart labels:** counted from this month backwards in steps of 2 (3 at accessibility sizes), so this month always has its name.

## 5. Design Decisions

| Decision | Alternatives Considered | Reason |
|----------|------------------------|--------|
| An empty tab is a scroll view as tall as the screen | `ContentUnavailableView` alone | Alone it can't scroll, and the largest text sizes cut it off |
| "Örneği kapat" stays on an empty tab | Only the notice in the list | Someone can delete everything in the sample; the way out must remain |
| The chart has its own legend | The system's | The system writes it in a grey of 3.4:1 on white |
| A missing income is a note, not an amount | "Gelir yazılmamış" at the amount's place | An amount never wraps, so words there would shrink |

## 6. Verification

- `UITests/MonthsTests.swift`: a month opens to a category and its record; the lake card says all its numbers.
- `UITests/InvestingTests.swift`: an asset opens to its figures; a plan says how much is paid and when the next payment is.
- `AppTests/LabelTests.swift`: every stored word has an English text, and labels of one kind differ.
- Pictures: to be looked at from CI.

## 7. Related Docs

- [Özet](../design/screens/ozet.md), [Aylar](../design/screens/aylar.md), [Yatırım](../design/screens/yatirim.md), [Borç](../design/screens/borc.md)
- [Shared design rules](../design/README.md)

## Backlinks
<!-- backlinks:start -->
- [Roadmap](../roadmap/ROADMAP.md)
- [Requirements traceability (generated)](../testing/TRACEABILITY.md)
<!-- backlinks:end -->
