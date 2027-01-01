---
id: IMPL-2027-01-01-date-limit
title: New records end a year ahead, old ones keep their date
status: in-progress
date: 2027-01-01
owner: Mert Efe Şensoy
related: [SRS, SCREEN-FORMS, IMPL-2026-12-30-moneycore]
---

# 2027-01-01 — New records end a year ahead, old ones keep their date

**Status:** Plan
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
