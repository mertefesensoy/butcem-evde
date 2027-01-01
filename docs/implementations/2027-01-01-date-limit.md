---
id: IMPL-2027-01-01-date-limit
title: New records end a year ahead, old ones keep their date
status: implemented
date: 2027-01-01
owner: Mert Efe Şensoy
related: [SRS, SCREEN-FORMS, IMPL-2026-12-30-moneycore]
---

# 2027-01-01 — New records end a year ahead, old ones keep their date

**Status:** Implemented, not tried on an iPhone
**Branch:** `agent/date-limit`

---

## 1. Problem / Motivation

A record could be dated 2062 by mistake. [MORNING.md](../../MORNING.md) left that open, because a simple limit in the date picker silently moves the date of an old record that lies outside it. The owner decided: "New records can't be dated more than a year ahead, old ones stay untouched, with tests."

**Plan**

1. `Day.latest(today:saved:)` in MoneyCore is the one place for the rule. `saved` is the date an existing record already has, nil for a new one.
2. `Ledger.newRecordDay(in:today:)` must not start a new record beyond it. An old record in 2062 puts December 2062 into Aylar, and "Kayıt ekle" on that page would start there, past every picker.
3. `DayRow` gets a required `latest`, so the compiler names every form with a date: a record, a purchase, a debt.
4. "Kaydet" asks the same rule again and refuses with a message under the date. The picker alone doesn't cover one case: the phone's clock or time zone goes back while a form is open.
5. Nothing in `Ledger.put`, `AppModel` or the backup reader: undo, restore and the stored file go through there, and they must keep every date.
6. Tests in MoneyCore (the arithmetic, the month's page, a backup) and in the app (every form, the picker itself, undo, restore, Siri), then a mutation check.

## 2. What Changed

| File | Change |
|------|--------|
| `Packages/MoneyCore/Sources/MoneyCore/Day.swift` | `Day.latest(today:saved:)`, the rule |
| `Packages/MoneyCore/Sources/MoneyCore/Months.swift` | `newRecordDay(in:today:)` starts today when the month begins after the limit |
| `App/Forms/FormRows.swift` | `DayRow` has a required `latest`, a range, and a place for a message |
| `App/Forms/FormField.swift` | The field `day`, the problem `tooFarAhead` and its text, `Day.notAfter(_:)` |
| `App/Forms/TransactionDraft.swift`, `TransactionForm.swift`, `PurchaseForm.swift`, `DebtForm.swift` | Each draft says where its calendar ends and checks the day when it is saved |
| `Strings/forms.json`, `Shared/Localizable.xcstrings` | "En fazla bir yıl sonrasını seçebilirsin." |
| `CalendarTests`, `LedgerTests`, `BackupTests` in MoneyCore; `FormsTests`, `ModelTests`, `IntentTests` in the app | The tests below |
| `docs/srs/SRS.md` | FR-CAL-003 |
| `docs/design/screens/forms.md`, `CHANGELOG.md`, `MORNING.md`, `docs/README.md` | Say how it is now |

### Every date in the app

| Date | Who sets it | Now |
|------|-------------|-----|
| A record: "Tarih" in Yeni kayıt (income, spending, investment, sale, transfer, carry-over) | The person | Ends one year ahead |
| The same in Kayıt, an existing record | The person | Ends one year ahead, or on the record's own day if that is later |
| The start of Yeni kayıt from a month's page | The app: that month's first day | Today, when that month begins after the limit |
| A purchase: "Tarih" in Alım ekle | The person | Ends one year ahead. Always a new record, also of an old asset; the days of earlier purchases stay |
| "İlk ödeme tarihi" in Yeni borç | The person | Ends one year ahead. It is the date of a new record; a plan that starts next month is normal, so "ahead" makes sense |
| The same in Borç, an existing plan | The person | Ends one year ahead, or on its own first payment if that is later |
| The instalments after the first | Worked out from the first | No limit: a loan runs for years |
| The day of an asset's price (Varlık, Fiyatlar) and of "Birikim" (Para ekle) | The app: today | Nothing to do |
| The purchase behind Yeni varlık | Has no day | Nothing to do |
| A goal | Has no date; the month it would be reached is worked out | Nothing to do |
| Siri and Shortcuts, "Kayıt ekle" | The app: today. The intent has no date | Nothing to do, and a test says so |
| The search on Aylar | Reads typed days and months, writes nothing | Nothing to do |
| The stored file, a backup of this app, the demo or the web version, "Geri al" | Existing records | Untouched, whatever their dates |
| The sample | The app: nothing after today | Nothing to do |

## 3. Implementation Approach

**One rule, three questions.** `Day.latest(today:saved:)` takes today and the day an existing record has in the ledger (nil for a new one) and returns the latest day allowed. It is pure. The calendar's range asks it, "Kaydet" asks it, and the start day of a month's page asks it. `saved` has no default, so that nobody forgets that an old record needs it.

**The saved day, not the chosen one.** A draft keeps the day its record had when the form opened. If the range followed the day being chosen, it would shrink as soon as somebody picks an earlier one.

**The picker never holds a day it can't show.** iOS's calendar shows a day outside its range as another one and doesn't say so. So `DayRow`'s range reaches `latest` or the chosen day, whichever is later. What stands there is what is saved, and "Kaydet" is the one that refuses.

**When "Kaydet" refuses.** The calendar offers no day beyond the limit, but the limit can move: somebody picks the last day, then the phone's clock or time zone goes back a day while the form is open. Then the message stands under the date, like every other one in the forms.

## 4. Mathematical / Statistical Details

Let today be day *d* of month *m* in year *y*. The limit is day min(*d*, *n*) of month *m* in year *y* + 1, where *n* is the number of days of that month in that year. The two differ only for 29 February, whose limit is 28 February, because the year after a leap year isn't one. The limit is therefore 365 days ahead, or 366 when a 29 February lies in between.

A date *x* is allowed for a new record when *x* ≤ limit, and for a record with the saved day *s* when *x* ≤ max(limit, *s*). There is no earliest day.

A day is a calendar day without a time ([FR-CAL-001](../srs/SRS.md#fr-cal-001)). For iOS's calendar it becomes noon of that day, so no change of the clocks moves it to another one.

## 5. Design Decisions

| Decision | Alternatives considered | Why this one |
|----------|------------------------|--------------|
| The check is in the forms | In `Ledger.put` or `AppModel.change` | Undo and restoring go through those. A check there would lose old records |
| An existing record can't move beyond the limit or its own day | No limit for existing records | A second look at a new record would be the way around the limit |
| A month's page beyond the limit starts a new record today | The limit's day, the nearest one | Only an old record with a wrong or a far year makes such a page. Neither day lies in that month, and a record nobody meant for next year would stay unnoticed there |
| "Kaydet" refuses and says so | Moving the day to the limit | The person would save a day they didn't choose |
| One new text | None, and trust the calendar | The case above, when the clock goes back, gets past the calendar |
| No ADR | One | The owner decided the rule in words, and nothing in the file format changes |

**What it can't do:** if the phone's own clock is wrong, "today" is wrong too, and with it the limit.

## 6. Verification

- [x] MoneyCore's tests on Linux ([run 53107781760](https://github.com/mertefesensoy/butcem-evde/actions/runs/53107781760)): `aNewRecordEndsOneYearAhead`, `oneYearAgreesWithTheCalendar` (1,600 days compared with Foundation's calendar), `anOldRecordReachesItsOwnDay`, `aNewRecordNeverStartsBeyondTheLimit`, `aFileMayHoldAnyDay`
- [x] The app's tests on iOS 27.2 ([run 53108045294](https://github.com/mertefesensoy/butcem-evde/actions/runs/53108045294), commit `7c514b9`): `DateLimitTests` (7), `DayRowTests`, `whatComesBackKeepsAnyDay`, `aSpokenRecordIsFromToday`. In the same run: 175 unit tests, 41 interface tests, and the audits of Yeni kayıt, Alım ekle and Yeni borç at normal and largest text
- [x] The pictures of that run: the date row in Kayıt, Alım ekle, Yeni borç and Borç, and Yeni kayıt at both text sizes, have the same layout as before
- [x] Mutation check, on the separate branch `agent/date-limit-mutants` that is never merged. Every break was noticed by tests meant for it:

  | What was broken | Tests that failed | Run |
  |---|---|---|
  | The limit one day too long | `aNewRecordEndsOneYearAhead`, `oneYearAgreesWithTheCalendar`, `anOldRecordReachesItsOwnDay` | [53108082209](https://github.com/mertefesensoy/butcem-evde/actions/runs/53108082209) |
  | 29 February without its fallback; a month's page without the limit | `aNewRecordEndsOneYearAhead`, `oneYearAgreesWithTheCalendar`; `aNewRecordNeverStartsBeyondTheLimit` | [53108297691](https://github.com/mertefesensoy/butcem-evde/actions/runs/53108297691) |
  | The saved day ignored in the rule; the reader moves far days | `anOldRecordReachesItsOwnDay`; `aFileMayHoldAnyDay` | [53108491496](https://github.com/mertefesensoy/butcem-evde/actions/runs/53108491496) |
  | The form of a record forgets the saved day | `anOldRecordFarAheadKeepsItsDay` | [53113473146](https://github.com/mertefesensoy/butcem-evde/actions/runs/53113473146) |
  | The debt form saves without the check | `aNewPlanCanStartOneYearAheadAndNoLater`, `anOldPlanFarAheadKeepsItsFirstPayment`, `anOldRecordOfTodayCannotMoveBeyondTheYear` | same run |
  | A purchase's limit follows the asset's last purchase | `aPurchaseCanBeOneYearAheadAndNoMore` | same run |
  | The row's range is wrong by a day, or doesn't reach the record's day | `itEndsAtTheLatestDayAndMovesNone` | same run |
  | Siri takes the last record's day | `aSpokenRecordIsFromToday` | same run |
  | A restore moves far days | `whatComesBackKeepsAnyDay` | same run |

  The record form, the debt form, the purchase and the row were broken once more in a second run that wasn't stopped, with the same result ([53112088084](https://github.com/mertefesensoy/butcem-evde/actions/runs/53112088084)).

  The last run shows "cancelled": it was stopped after the unit tests, to give the Mac back.
  Its six breaks (the last six rows) were in one commit; each failure was matched to its break by the code it goes through.

  Two tests passed but were never seen failing: `aNewRecordCanBeOneYearAheadAndNoMore` and `theYearFollowsTheClock`. The check on "Kaydet" was taken out of the debt form only, not out of the form of a record.
- [ ] The message under the date has not been seen in a picture. It needs a clock that goes back while a form is open; its logic and its text are tested
- [ ] On an iPhone: the calendar in Yeni kayıt is grey after the limit

## 7. Related Docs

- [Forms, new record to goal](../design/screens/forms.md)
- [MoneyCore, the rules without an interface](2026-12-30-moneycore.md)
- [One backup format, read forgivingly (ADR-0015)](../architecture/adr/0015-backup-and-restore.md)

## Backlinks
<!-- backlinks:start -->
- [Günaydın Mert](../../MORNING.md)
- [Documentation map](../README.md)
- [2027-01-01 — Ready for the App Store](2027-01-01-store-ready.md)
- [Requirements traceability (generated)](../testing/TRACEABILITY.md)
<!-- backlinks:end -->
