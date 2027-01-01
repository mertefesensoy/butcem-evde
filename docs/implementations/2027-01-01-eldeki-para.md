---
id: IMPL-2027-01-01-eldeki-para
title: Income reaches net worth through "Eldeki para"
status: in-progress
date: 2027-01-01
owner: Mert Efe Şensoy
related: [SRS, ADR-0019, ADR-0028, ADR-0017, ADR-0015]
---

# 2027-01-01 — Income reaches net worth through "Eldeki para"

**Status:** In progress
**Branch:** `agent/eldeki-para`

---

## 1. Problem / Motivation

Recorded income never reached net worth. The owner found it while testing the first TestFlight build and set the rule in [ADR-0019](../architecture/adr/0019-money-in-hand.md). What the rule leaves open is in [ADR-0028](../architecture/adr/0028-money-in-hand-the-open-questions.md); the owner accepted those answers for version 1.0 on the same day.

**Plan**

1. **Core first,** because the Linux job compiles and tests it in minutes: the figure, net worth, "Para ekle", the sample, the backup key, restoring, the widgets' file. Tests with the owner's numbers.
2. **The app:** the row and the question on Özet, the two choices for an older file, the sentence below zero, the note after a Yatırım record, the forms' texts, the restore preview, the lake's words, the widgets' level.
3. **Pictures and audits** of every new state, at normal and at the largest text size.
4. **Words that are no longer true:** the privacy policy (what the widgets' file holds), the support page, the store text and pictures.
5. **Mutation checks** on the two places where a small mistake would be quiet: nothing against 0 in an older file, and the date up to which records count.

## 2. What Changed

| File | Change |
|------|--------|
| `MoneyCore/CashInHand.swift` (new) | The figure, the answer to "Şu an elinde ne kadar var?", the sum from the records, and what coming days will change |
| `MoneyCore/Water.swift`, `Ledger.swift` | Net worth has three parts: assets, money in hand, debt. What is below zero is missing, like debt |
| `MoneyCore/Goals.swift`, `Sample.swift` | "Para ekle" on the main goal lowers the opening amount. In the sample "Vadesiz hesap" became Eldeki para, 15.000 |
| `MoneyCore/Backup.swift`, `RestorePlan.swift` | The optional key `ep`, and what a restore does to it. Goal money and the opening amount are balanced against each other |
| `MoneyCore/Ledger.swift`, `App/States/DeleteQuestion.swift`, `App/Forms/AssetForm.swift`, `FormPage.swift`, `App/Navigation/TabParts.swift`, `App/Goal/GoalDetails.swift` | Goal money goes back to money in hand when it is lowered or deleted, if the person wants that ([FR-CSH-006](../srs/SRS.md#fr-csh-006)) |
| `App/Intents/AddRecordIntent.swift` | Siri says that an investment left money in hand, as the bar in the app does |
| `MoneyCore/WidgetSnapshot.swift` | Money in hand, and one sum for each of the next 62 days on which a record falls |
| `App/Summary/SummaryScreen.swift`, `NetWorthLake.swift` | The row, the two choices, the sentence below zero, the lake's words |
| `App/Forms/FormRows.swift` | A form asks for its keyboard again until it is there (see 5) |
| `App/Forms/CashInHandForm.swift` (new), `FormSheet.swift`, `FormField.swift`, `Navigation/FormRoute.swift` | The question as a form. Zero is an answer there, an empty field isn't |
| `App/Forms/TransactionForm.swift`, `TransactionDraft.swift`, `AssetForm.swift`, `PurchaseForm.swift`, `App/Goal/AddMoneySheet.swift` | The short explanations, each only once money in hand is counted |
| `App/Model/AppModel.swift`, `App/States/Undo.swift` | The bar after a new investment record, with "Varlık ekle" |
| `App/Restore/RestoreSheet.swift`, `RestoreSummary.swift` | "Eldeki para" now and after the restore, and the opening amount among the settings |
| `Shared/Widgets/SnapshotEntry.swift`, `NetWorthWidgetView.swift` | An entry for each day money in hand changes; the level comes from the same function as on Özet |
| `App/Debug/SampleStates.swift` (new), `LaunchOptions.swift`, `scripts/ci/tab-labels.py` | Four screens for the pictures and the audit: `eldeki-para`, `eldeki-para-sor`, `eldeki-para-eksi`, `yatirim-kaydi` |
| Privacy policy, support page, store text, briefs, [DESIGN.md](../../DESIGN.md) | Sentences that were no longer true, and three new answers on the support page |

## 3. Implementation Approach

**Derived, never stored.** The ledger keeps one number, the opening amount. Everything else is added up from the records each time it is asked for, so an edit, a deletion, an undo or a restore can't leave a wrong figure behind. The same idea as for debts: what depends on the day is calculated for a day.

**One function for net worth.** Özet, the lake, the copied text and the widget all ask `NetWorth` or, in the widget, `WidgetSnapshot`, which a test compares with it day by day.

**Nothing is not zero.** `openingCash` is an optional. Nil means "nobody has said": net worth is then what it was before this change, and Özet asks. Zero means "it starts at 0": that is every new ledger.

**The key stands beside the lists.** The plan put it into `genel`, where the other settings are. A test with an otherwise empty ledger then failed, and the reason was worth more than the test: the web version replaces its whole `genel` entry with the one from a file. A phone with records but no goal would have written a `genel` holding only the new key, and the web version would have lost its goal and dollar rate. So `ep` is a key of its own at the top, which the web version ignores.

## 4. Mathematical / Statistical Details

For a day *t*, with the opening amount *e* and the records *r* with day *d(r)*, amount *a(r)*:

> Eldeki para(t) = e + Σ s(r) · a(r), over all r with d(r) ≤ t
>
> s = +1 for income and sales, −1 for spending and investments, 0 for transfers and carry-overs

Net worth(t) = assets + Eldeki para(t) − debt(t).

- **The answer x on day t** sets e = x − Σ s(r) · a(r). Records up to t are in that sum, so the figure is x at once, and later records go on from there. A record that is added afterwards with an earlier day changes the figure, as it should.
- **The lake.** Owned = assets + max(0, Eldeki para). Missing = debt + max(0, −Eldeki para). Water = (owned − missing) ÷ owned, and owned − missing is net worth in every case. Sample: owned 284.500, missing 70.100, water 75,4%. With Eldeki para at −12.400: owned 269.500, missing 82.500, net worth 187.000, water 69,4%.
- **Goal money.** "Para ekle" with an amount *m* sets e → e − m and "Birikim" → b + m, so e + b stays the same, and with it net worth. A restore takes *e* from one side and merges the assets one by one. With *b* as that side has it and *b'* as it is afterwards, the opening amount becomes e − (b' − b): e + b is again the same. Compared asset by asset, by id, so a "Birikim" with another name is still the same money.
- **The owner's example:** 203.000 − 5.000 − 100.000 = 98.000, and with a stock of 3.200 net worth is 101.200.
- All of it in `Decimal`, so there is no rounding.

## 5. Design Decisions

- **Goal money is offered back, not given back.** Somebody who lowers "Birikim" has either moved the money to their account or spent it. The app can't know which, so the first is chosen already and the other is one tap away.
- **The owner's rule** is [ADR-0019](../architecture/adr/0019-money-in-hand.md). **My answers where it is silent** are in [ADR-0028](../architecture/adr/0028-money-in-hand-the-open-questions.md). The owner accepted them for version 1.0 on 1 January 2027.
- **A bar, not a question, after an investment record.** An alert would stop everybody who only wants to write the record down. The bar is the one that undo uses, goes after ten seconds and never covers a button.
- **The field starts empty** and today's figure stands under it. A filled field would have to be cleared first.
- **A form asks for its keypad more than once.** The pictures on iOS 26.5 showed "Şu an elinde ne kadar var?" without its keypad, every time in two runs ([53114925250](https://github.com/mertefesensoy/butcem-evde/actions/runs/53114925250), [53116569823](https://github.com/mertefesensoy/butcem-evde/actions/runs/53116569823)), and "Yeni borç" once at the largest text. The field asks while the sheet is still opening, and iOS 26 can forget that. Now the form looks every 150 ms, eight times at most, and stops as soon as the field has the keyboard. A fixed delay would be simpler, but every form would open later for it. In the pictures with the repair every form has its keyboard ([53119786065](https://github.com/mertefesensoy/butcem-evde/actions/runs/53119786065)). No test watches this: it only shows on iOS 26, and the interface tests run on iOS 27, so the pictures are the check.
- **The widget has one line in its sky.** Below zero, that line names Eldeki para and not the debt, because it is the one to put right. Özet has both.
- **"Kayıtlarından hesapla" shows its result first,** on the button. With years of records and no opening amount it can be far from the truth, and nobody should find that out afterwards.

### What a fresh review found

An agent that had built none of it read the code against the owner's rule. It ran nothing. All ten findings were right, and all ten are repaired:

| # | Finding | Repair |
|---|---|---|
| 1 | **Critical.** A restore made or lost goal money. Income 50.000, 20.000 of it put aside, then the backup from before that: net worth 70.000 | The balance in section 4, and `aRestoreNeitherMakesNorLosesGoalMoney` |
| 2 | Once "Geri al" was gone, goal money couldn't go back to the hand | A second button in the question before "Birikim" is deleted, and a toggle when its amount gets smaller |
| 3 | An old backup wasn't asked about when the phone had as little as one record. Its records then counted on top of an opening amount of 0 | It is asked about unless the two share a record |
| 4 | "Kayıtlarından hesapla" counted goal money twice | It starts at 0 less "Birikim", and says so |
| 5 | Two texts on Özet contradicted the form: whether a cash asset is kept or deleted | The advice to delete a salary account now belongs to "Kayıtlarından hesapla" alone |
| 6 | Siri said nothing about the money that left, and a record changed to Yatırım got no offer | Both do now |
| 7 | Below zero the text only thought of a missing income | It names the starting amount too, which is the likelier reason in a new ledger |
| 8 | "Varlıklarının toplamı" also holds Eldeki para, which isn't a Varlık in the app's own words | "Sahip olduklarının toplamı" |
| 9 | At exactly 0 TL the card on Özet was gone, while the widget said "0 TL" | The card stays once money in hand is counted |
| 10 | The repaired keypad could be pulled back from a field that the person had just tapped | It stops when another field has it |

It also named tests that could hardly fail. They now delete and undo for real, compare the copied text with a written figure, and let the app stand open over midnight.

## 6. Verification

- [x] MoneyCore on Linux: 222 tests passed, 19 of them in `CashInHandTests` ([run 53114288619](https://github.com/mertefesensoy/butcem-evde/actions/runs/53114288619))
- [x] After the repairs of section 5: 226 core tests passed ([run 53124544637](https://github.com/mertefesensoy/butcem-evde/actions/runs/53124544637))
- [x] A backup written here, sent through the real web version and read back: the same bytes as the fixture `sample-through-web.json`
- [x] The app's tests on iOS 27.2: 185 app tests and 44 interface tests, among them `CashTests` in both, none failed ([run 53114925250](https://github.com/mertefesensoy/butcem-evde/actions/runs/53114925250), commit `d0b77fb`). Its audit covered the five tabs, not yet the new screens
- [x] Pictures of the four new screens on the small iPhone with iOS 26.5, light, dark and at the largest text, looked at one by one. Compared with the run before this feature ([53111944117](https://github.com/mertefesensoy/butcem-evde/actions/runs/53111944117)), only Özet, "Para ekle", the restore preview and the forms' cursors and keyboards changed
- [x] All 46 interface tests and 188 of 189 app tests after the repairs ([run 53124822667](https://github.com/mertefesensoy/butcem-evde/actions/runs/53124822667)). The one that failed was the new test itself: it wrote a salary down as a spending, so the figure went to 14.000 instead of 16.000. The app was right
- [x] Pictures of the new screens on three iPhones, looked at
- [ ] Audits of the four new screens without an open finding, in the full run that the pull request names. The first audit at the largest text ([run 53122496709](https://github.com/mertefesensoy/butcem-evde/actions/runs/53122496709), stopped by the next push) doubted the lake card and the months of the chart on `eldeki-para-sor` and `yatirim-kaydi`. Both are Özet in another state, and for Özet the same doubts are explained and measured each time in `UITests/AuditExceptions.swift`. The list went by the screen's name; now it knows that these are the same page. The next run (53124822667) had five more findings, each compared with its picture:
  - "Para ekle": the exceptions named the sheet's old sentence. The new one is whole at both sizes
  - "Şimdi görünen": one whole line, like the others of its kind
  - "= 120" on Varlık, the line under the typed amount: the tool refused to measure it, because "another text lies in its place". It took three repairs of the tool; the app was right each time:
    1. I guessed that a neighbour reaches into it by a few points, and let the tool leave such a strip out. That didn't help this line, and it had a mistake of its own: `CGRect.height` is never negative, so a text over the whole element passed as "enough left", and a place beside it was measured. [Run 53133133442](https://github.com/mertefesensoy/butcem-evde/actions/runs/53133133442) reported 1.2 to 1 for "Kaydet" (Alım ekle, Varlık) and "Bitti" (Ayarlar), while its pictures show black letters on near-white glass
    2. The tool asks before it cuts. Every strip that it may still measure, half of the button or more, has at least 20 to 1 in those three pictures. [Run 53140741848](https://github.com/mertefesensoy/butcem-evde/actions/runs/53140741848) had "= 120" left
    3. What lies in its place is its own field: iOS gives a form's field the frame of the whole row. Such a field no longer counts as another text. Proved before the next full run, with five forms opened four times each ([run 53144121094](https://github.com/mertefesensoy/butcem-evde/actions/runs/53144121094), a side branch, never merged): the line has 6.0 to 1, also at the place where it had failed. Earlier runs were green because a swipe mostly stopped with this line under the bar, where nobody has to measure it. The log now also names what stands in the way
  - "Nelerden oluşuyor?" below the offer to add an asset: at the largest text the bar covers the place where a swipe begins, so the test couldn't get there to measure it. It measures the heading on Özet instead, which is the same page without the bar. **For a person** the bar goes away by itself after ten seconds; only pictures and audits hold it still
- [x] Mutation check of the core: four broken versions on branches of their own, never merged. Each break failed the tests meant for it:

  | What was broken | Tests that failed, among others | Run |
  |---|---|---|
  | An older file starts at 0 instead of asking | `anOlderFileChangesNothingUntilThePersonChooses`, `goldenNumbersOfTheDemosOwnData`, `weOpenTheDemosBackup` | [53116155758](https://github.com/mertefesensoy/butcem-evde/actions/runs/53116155758) |
  | Records dated ahead count at once | `aRecordCountsFromItsDayOn`, `theFigureIsWhatThePersonSaid` | [53116159623](https://github.com/mertefesensoy/butcem-evde/actions/runs/53116159623) |
  | The widget counts today's records twice | `theWidgetFollowsRecordsDatedAhead`, `theWidgetAgreesWithTheLedgerForItsWholeLife` | [53116163700](https://github.com/mertefesensoy/butcem-evde/actions/runs/53116163700) |
  | An older backup on an empty phone isn't asked about | `anOlderBackupOnANewPhoneIsAskedAbout` | same run |
  | "Para ekle" doesn't lower Eldeki para | `moneyForTheGoalOnlyMoves`, `addingToTheGoalNeedsOnlyAnAmount` | same run |
  | A restore takes the file's opening amount without balancing goal money | `aRestoreNeitherMakesNorLosesGoalMoney` | [53124549571](https://github.com/mertefesensoy/butcem-evde/actions/runs/53124549571) |
  | An old backup of other records isn't asked about | `anOlderBackupOfOtherRecordsIsAskedAbout` | same run |
  | "Kayıtlarından hesapla" starts at 0 although money was put aside | `countingFromTheRecordsDoesNotCountGoalMoneyTwice` | same run |
  | Undoing a deletion takes the returned money twice | `goalMoneyGoesBackToTheHand` | same run |

- [x] Mutation check of the app: seven breaks at once on the branch `agent/cash-app-mutants`, never merged ([run 53116569823](https://github.com/mertefesensoy/butcem-evde/actions/runs/53116569823)). Ten tests failed, and every break is among them. The run shows "cancelled": I stopped it after its tests, to give the Mac back:

  | What was broken | Tests that failed |
  |---|---|
  | The offer to add the asset comes although no money left | `theBarSaysNothingWhenNothingLeft` |
  | The offer stays after another change | `anotherChangeTakesTheOfferAway` |
  | An empty answer to "Şu an elinde ne kadar var?" counts as 0 | `theQuestionTakesZeroButNotNothing` |
  | The restore preview says "Yok" for an opening amount of 0 | `thePreviewNamesTheOpeningAmount` |
  | The widget doesn't wake up on the day of a record dated ahead | `aRecordDatedAheadCountsFromItsDay` |
  | The widget leaves out an Eldeki para below zero | `theNetWorthWidgetHasTheLakeOfOzet`, for both amounts below zero |
  | The record form takes any day (FR-CAL-003) | `aNewRecordCanBeOneYearAheadAndNoMore`, `theYearFollowsTheClock`, `anOldRecordFarAheadKeepsItsDay`, `anOldRecordOfTodayCannotMoveBeyondTheYear` |

- [ ] On an iPhone: the owner's internal build

## 7. Related Docs

- [Özet](../design/screens/ozet.md#eldeki-para) and [Forms](../design/screens/forms.md#eldeki-para), the briefs
- [Widgets get a small file (ADR-0017)](../architecture/adr/0017-the-widgets-snapshot.md)
- [One backup format, read forgivingly (ADR-0015)](../architecture/adr/0015-backup-and-restore.md)
- [Ready for the App Store](2027-01-01-store-ready.md)
