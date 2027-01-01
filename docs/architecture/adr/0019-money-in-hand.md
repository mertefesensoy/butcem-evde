---
id: ADR-0019
title: Income reaches net worth through "Eldeki para"
status: accepted
date: 2027-01-01
owner: Mert Efe Şensoy
related: [SRS, ADR-0015, ADR-0017, ADR-0028]
---

# ADR-0019: Income reaches net worth through "Eldeki para"

## Context

Net worth was every asset minus the instalments left, as in the original demo. Nothing that was recorded as income, spending or investment changed it. Somebody who entered 203.000 TL of income, 5.000 TL of spending, 100.000 TL of investing and a stock worth 3.200 TL saw a net worth of 3.200 TL. The owner found this while testing the first TestFlight build and decided the rule below on 1 January 2027.

## Decision

**The figure.** "Eldeki para" = opening amount + income + investment sales − spending − investment records, for the records dated up to today. Transfers and carry-overs don't change it.

**Net worth** = all assets + Eldeki para − remaining debt. It is the same figure on Özet, in its lake, in copied text and in the widgets.

**Calculated, never stored.** Only the opening amount is kept. The rest is added up from the records each time, so editing, deleting and undoing stay right.

**Behaviour**

1. Özet shows "Eldeki para" under "Nelerden oluşuyor?". A tap asks "Şu an elinde ne kadar var?" and sets the opening amount so that the figure matches the answer.
2. A new user starts at 0 without a question.
3. A file or a backup without the value changes nothing silently. Özet offers two choices: enter the amount you have now, or calculate it from your records.
4. "Para ekle" on the main goal takes the money out of Eldeki para and taking it back returns it, so net worth stays the same. Further goals don't touch it, because they aren't part of net worth.
5. After a Yatırım record the app says that the money left Eldeki para and offers to add the asset.
6. The forms say that a salary account isn't also added as a Nakit asset, and that a carry-over isn't needed.
7. It may be below zero. The app shows that plainly, with a way to correct it, and the lake is still right.
8. The backup gets one new optional key. Older backups and the web version's still open.

## How it is built

The opening amount is `LedgerSettings.openingCash`. It has three states, and the difference between the last two is the whole of point 3:

| Value | Means | Net worth |
|-------|-------|-----------|
| a number | the person answered, or chose to count from the records | assets + Eldeki para − debt |
| `0` | a new ledger | the same |
| nothing | a file from before this decision, with records in it | assets − debt, as it always was |

In the backup it is the key `ep`, beside the lists. It is written whenever it has a value, 0 included. The web version and the original demo ignore it. It isn't in the entry `genel` of `ay`, where the other settings are: the web version replaces its own settings and goal with that entry, so a backup with nothing but records must not have one.

**The lake** ([FR-LAK-002](../../srs/SRS.md#fr-lak-002)). Full height is what is owned: the assets, and Eldeki para when it is above zero. The sky is what is missing: the instalments left, and Eldeki para when it is below zero. The water is the difference, so it is net worth in every case. "Kalan borç" keeps meaning instalments only.

**The widgets** draw days on which the app wasn't opened, and a record dated ahead counts from its day on. So the snapshot holds Eldeki para and, for each of the next 62 days on which it changes, one sum. It doesn't say which records made it. With the app's lock on, neither is in the file. This extends [ADR-0017](0017-the-widgets-snapshot.md).

## The golden numbers

The demo's own data has no opening amount, so its golden numbers are what they were; the tests that read it are unchanged. In our sample the asset "Vadesiz hesap" of 15.000 became Eldeki para of 15.000, and net worth is still 214.400. Opened in the web version or in the original demo our sample shows 199.400, because neither knows the key.

## Consequences

- Recording an investment without adding the asset lowers net worth until the asset is there. Point 5 exists because of that.
- An instalment leaves the debt on its day, but Eldeki para only changes when its payment is recorded. Until then net worth is too high by one instalment. The support page says so.
- [ADR-0021](0021-what-plays-the-drop.md) argued that a Yatırım record raises no level because records don't reach net worth. They do now. Its decision stands for another reason: such a record moves money from one part of net worth to another.

## Alternatives considered

- **Store the balance and change it with each record.** An edit, a deletion, an undo or a restored file could leave it wrong, and nobody could tell.
- **Count from 0 in an old file.** Net worth would change after an update without the person having done anything.
- **Keep a cash asset in step with the records.** The web version and the demo would show the same figure, but the asset can be edited, deleted or marked as part of the goal, and then the sum is wrong.

## Backlinks
<!-- backlinks:start -->
- [Changelog](../../../CHANGELOG.md)
- [Günaydın Mert](../../../MORNING.md)
- [Widgets get a small file that follows the calendar](0017-the-widgets-snapshot.md)
- [The drop plays only where water rises in front of the person](0021-what-plays-the-drop.md)
- [What "Eldeki para" does where the rule is silent](0028-money-in-hand-the-open-questions.md)
- [Every release opens the files of all earlier ones](0029-every-release-opens-older-files.md)
- [Architecture decision records](README.md)
- [Forms, new record to goal](../../design/screens/forms.md)
- [Income reaches net worth through "Eldeki para"](../../implementations/2027-01-01-eldeki-para.md)
- [Every release opens the files of all earlier ones](../../implementations/2027-01-01-release-files.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
