---
id: IMPL-2026-12-31-SEARCH
title: 2026-12-31 — Searching the records on Aylar
status: implemented
date: 2026-12-31
owner: Mert Efe Şensoy
related: [SRS, SCREEN-AYLAR, ADR-0027]
---

# 2026-12-31 — Searching the records on Aylar

**Status:** Implemented, not tried on an iPhone
**Branch:** `agent/search`, cut from `agent/design-lift` (eb9ce0d)

---

## 1. Problem / Motivation

Whoever looks for one payment has to know its month, open it, and open its category. The [second review](../reviews/2026-12-30-reviews.md) gave Aylar 2 of 4 points for efficiency for that reason, and Aylar has one of the two lowest critique scores. The brief asks to keep improving the lowest-scoring screen (section 6, step 6).

**Plan, 15:03**

1. `Ledger.transactions(matching:language:label:)` in MoneyCore finds the records. No screen in it, so Linux can test it.
2. iOS's own search field on Aylar. While there is something in it, the records that were found stand in place of the months.
3. The search starts after a pause in typing and runs beside the main thread, so that typing never waits for it.
4. A found record behaves like the same record on a month's page: tap to edit, swipe, long press.
5. A picture and an audit of the screen with results (`aylar-ara`), core tests, one interface test.

## 2. What Changed

| File | Change |
|------|--------|
| `Packages/MoneyCore/Sources/MoneyCore/Search.swift` | The search |
| `Packages/MoneyCore/Tests/MoneyCoreTests/SearchTests.swift` | Its tests |
| `App/Months/RecordSearch.swift` | The records that were found, and the pause before searching |
| `App/Months/MonthsScreen.swift` | The search field, and what stands under it |
| `App/Debug/LaunchOptions.swift` | `aylar-ara`, for the picture and the audit |
| `Strings/months.json` | Two texts |
| `UITests/MonthsTests.swift` | A person searches, narrows it down and opens a record |

## 3. Implementation Approach

`transactions(matching:language:label:)` takes what was typed and returns the records that match, newest first. It changes nothing. It needs `label` because the names of the categories belong to the app and not to the core. An empty search finds nothing, so the caller shows the months.

`RecordSearch` holds the words and the records that belong together, so the page never shows results under other words. It starts again when the text or the ledger changes: a record that was edited or deleted from the results is right at once, without the pause.

## 4. Mathematical / Statistical Details

**When a record matches.** The text is split at spaces. A record matches when *every* word fits it, and a word fits when at least one of these is true:

| The word | Example |
|---|---|
| is part of the category's name or of the note | "mark" finds Market |
| begins the month's name | "kas" finds Kasım |
| is the day of the month or the year | "15", "2026" |
| begins the amount, typed with or without dots | "14.3", "14300" find 14.300,00 TL; "300" doesn't |

"TL", "lira" and "₺" are left out when there are other words. More words can only make the list shorter.

**The same letters.** Both sides are written in lower case, taken apart into letters and accents, the accents are dropped, and ı counts as i. So "SAĞLIK", "sağlık" and "saglik" are one word, whatever the keyboard.

## 5. Design Decisions

See [ADR-0027](../architecture/adr/0027-search-on-aylar.md).

| Decision | Alternatives considered | Why this one |
|----------|------------------------|--------------|
| An amount has to begin with the number | Anywhere in it | "300" would find 14.300, 23.000 and 1.300, and the list would be useless |
| "Kayıt ara" in the empty field | "Kayıtlarda ara", the first choice | It just fitted at the largest text and touched the end of the field. Apple's audit called it cut off in [run 52962035795](https://github.com/mertefesensoy/sip/actions/runs/52962035795) |
| A pause of 0.2 seconds | At every letter | With thousands of records every letter would sort and draw a list nobody reads |
| Records in place of the months | A page of its own | One tap less, and clearing the field brings the months back |

## 6. Verification

- [x] `SearchTests` in the MoneyCore job on Linux
- [x] Mutation check: `Search.swift` broken in 16 places, one at a time, such as "one word is enough" or "a day never fits". A test failed each time ([run 52972528566](https://github.com/mertefesensoy/sip/actions/runs/52972528566), on the throwaway branch `probe/mutations`)
- [x] `testSearchingTheRecords` and the pictures ([run 53007219311](https://github.com/mertefesensoy/sip/actions/runs/53007219311)), and the audit of `aylar-ara` at both sizes ([run 52972641093](https://github.com/mertefesensoy/sip/actions/runs/52972641093))
- [ ] On a phone: typing stays smooth, and VoiceOver finds the results

## 7. Related Docs

- [Aylar](../design/screens/aylar.md#search)
- [Speed with many records](2026-12-31-speed.md)

## Backlinks
<!-- backlinks:start -->
_No other document links here yet._
<!-- backlinks:end -->
