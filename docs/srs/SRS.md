---
id: SRS
title: Software Requirements Specification, Bütçem Evde
status: draft
date: 2026-12-30
owner: Mert Efe Şensoy
related: [ARCHITECTURE, ROADMAP, TEST-STRATEGY]
---

# Software Requirements Specification

**Product:** Bütçem Evde, a personal budget, savings and instalment tracker for iPhone.
**Source of the rules:** the original demo in `demo/`. Its calculation rules are the specification; this document writes them down so a test can point at them.

## 1. Introduction

Bütçem Evde records what a person types: income, spending, investments, assets, instalments and savings goals. It connects to no bank, moves no money and gives no advice. Everything stays on the phone.

| Term | Meaning |
|------|---------|
| Ledger | All of a person's records: transactions, assets, debts, goals and rates |
| Lot | One purchase of an asset: day, quantity, unit price and, for a dollar asset, the lira rate on that day |
| Goal account | Assets marked as belonging to the main savings goal |
| Money in hand | "Eldeki para": the money that isn't in an asset, worked out from the opening amount and the records |
| Portfolio | Assets outside the goal account that are neither crypto nor cash |
| Lake, bowl | The two ways the app shows water; the level is always a true number ([DESIGN.md](../../DESIGN.md)) |
| Backup | The JSON file shared with the web version, `surum` 1 |

## 2. Overall description

### 2.1 Constraints

#### CON-001
**No Mac.** Every iOS build, test and picture comes from a GitHub macOS runner. Face ID, haptics, sound, notifications and Lock Screen widgets can't be verified there.

#### CON-002
**Nothing leaves the phone.** No network calls, analytics, ads or third-party packages.

#### CON-003
**The backup format is shared.** Field names, their meaning and `surum` 1 stay readable by the web version, which rejects any other `surum` and drops keys it doesn't know.

#### CON-004
**iOS 17 is the minimum,** built with the iOS 27 SDK, Swift 6 language mode and no warnings.

## 3. Specific requirements

Status is `planned`, `implemented`, `deferred` or `dropped`. Verify is `T` (automated test), `S` (reviewed picture), `I` (inspection) or `D` (device check, which can't happen before the owner has a build on a phone).

### 3.1 Numbers and money

#### FR-NUM-001
**Statement:** Money, quantities, prices and rates are exact decimals from the keypad to the file and back; no value passes through binary floating point. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### FR-NUM-002
**Statement:** Typed numbers are read with the keypad's own decimal separator, so 12.345 typed on a "." keypad is twelve and a bit, never twelve thousand. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### FR-NUM-003
**Statement:** While a number is typed, the form shows the value it understood, with grouping. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T, S

#### FR-NUM-004
**Statement:** Opening a record and saving it without a change leaves every number the same, on both kinds of keypad. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### FR-NUM-005
**Statement:** Numbers are written the Turkish way, 1.234,56 and %43,9, whatever the phone's language and region. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

### 3.2 Calendar

#### FR-CAL-001
**Statement:** Days are calendar days without a time zone, and the 31st falls back to a short month's last day. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### FR-CAL-002
**Statement:** If the app stays open past midnight, or returns the next day, every figure is recalculated for the new day. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### FR-CAL-003
**Statement:** A new record, purchase or instalment plan can't be dated more than one calendar year ahead, the last day included; a record that already exists keeps its day, however far ahead, unless the person changes it. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

### 3.3 Transactions and months

#### FR-TRX-001
**Statement:** A transaction has a day, a kind, a category, an optional note and an amount; the kinds are spending, income, investment, investment sale, transfer and carry-over. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### FR-TRX-002
**Statement:** Investing is not spending, and sales, transfers and carry-overs stay out of the income, spending and investment totals. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### FR-TRX-003
**Statement:** The savings rate is income minus spending, divided by income; with no income there is no rate. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### FR-TRX-004
**Statement:** Yearly averages divide by the number of months that have records. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### FR-TRX-005
**Statement:** The categories a person uses most are offered first, and "Diğer" is always in sight for spending. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### FR-TRX-006
**Statement:** A new record starts with the amount, large, with the keypad up; frequent categories are chips, and saving takes at most three taps after the digits. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T, S

#### FR-TRX-007
**Statement:** All records can be searched from Aylar by category, note, day, month, year and the beginning of the amount; capitals, accents and the two kinds of i make no difference. · **Pri:** Could · **Target:** 1.0 · **Status:** implemented · **Verify:** T, S

### 3.4 Assets

#### FR-AST-001
**Statement:** An asset's value is quantity times price, times today's rate for a dollar asset; the portfolio leaves out crypto, cash and the goal account. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### FR-AST-002
**Statement:** A dollar asset's cost in lira uses the rate stored with each purchase, so the exchange gain is part of the return. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### FR-AST-003
**Statement:** When a purchase rate is missing the app says "kur bilgisi yok", shows the gain in dollars only, leaves the asset out of lira returns and says that the total is partial; it never guesses a rate. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T, S

#### FR-AST-004
**Statement:** Adding a purchase recalculates the average cost and keeps the purchase as a lot. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### FR-AST-005
**Statement:** The portfolio's return is profit or loss plus dividends received. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

### 3.5 Instalments

#### FR-DBT-001
**Statement:** An instalment due today or earlier counts as paid. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### FR-DBT-002
**Statement:** The card plan adds up the remaining card instalments month by month, and the app says they are not entered again as spending. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

### 3.6 Goals

#### FR-GOL-001
**Statement:** The main goal's progress is what the person already has towards it plus the goal account, divided by its price; that contribution isn't part of net worth. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### FR-GOL-002
**Statement:** The time left is the remaining amount divided by the monthly saving, rounded up to whole months, and the month it would be reached is shown. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### FR-GOL-003
**Statement:** Money can be added to the main goal from the lake with an amount alone; it leaves money in hand, so net worth stays the same. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### FR-GOL-004
**Statement:** Further goals can be kept beside the main one, each with a name, a price and an amount saved, and they survive a trip through the web version. · **Pri:** Should · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### FR-GOL-005
**Statement:** An amount just added to a goal can be taken back until another record changes, and nothing else changes with it. · **Pri:** Should · **Target:** 1.0 · **Status:** implemented · **Verify:** T

### 3.7 Summary

#### FR-SUM-001
**Statement:** Net worth is every asset's value plus money in hand, minus the instalments left, and is the same figure on the summary, in its lake, in copied text and in the widgets. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### FR-SUM-002
**Statement:** The summary shows what net worth is made of, this month, the last twelve months and the last two years with records. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T, S

#### FR-SUM-003
**Statement:** For the demo's sample ledger on 2026-12-29, and for the app's own, in which the current account is money in hand, the app gives net worth 214.400, portfolio 188.200, return 25.100, debt 70.100, left to goal 504.700, "3 yıl 7 ay" at 12.000 a month, December income 84.500 and spending 53.560, and a card plan of 4250, 4250, 4250, 4250, 2400. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### FR-CSH-001
**Statement:** Money in hand, "Eldeki para", is the opening amount plus income and investment sales, minus spending and investment records, for records dated up to today; transfers and carry-overs don't change it, and it is always worked out from the records. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### FR-CSH-002
**Statement:** The summary shows money in hand among the parts of net worth; a tap asks how much the person has now and sets the opening amount so that the figure matches the answer; a new ledger starts at 0 without a question. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T, S

#### FR-CSH-003
**Statement:** A file or backup without an opening amount keeps the net worth it had, and the summary offers to enter the amount or to calculate it from the records. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T, S

#### FR-CSH-004
**Statement:** Money in hand may be below zero; the summary then says so and offers a way to correct it. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T, S

#### FR-CSH-005
**Statement:** After an investment record the app says that the money left money in hand and offers to add the asset; the forms say that a salary account isn't also an asset and that a carry-over isn't needed. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T, S

#### FR-CSH-006
**Statement:** Money put aside for the main goal can go back to money in hand at any later time: whoever lowers or deletes it is offered that, and net worth then stays the same. A restore neither creates nor loses such money. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

### 3.8 Storage and backup

#### FR-STO-001
**Statement:** A change is written to the file atomically before it is shown, and a file that can't be read is never overwritten. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### FR-STO-002
**Statement:** The ledger file has an explicit protection class, a locked phone is told apart from a damaged file, and widgets read only a small separate snapshot. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T, D

#### FR-STO-003
**Statement:** A full disk, a damaged file and an empty ledger each have a clear screen that says what happened and what to do. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T, S

#### FR-STO-004
**Statement:** Deleting a record can be undone. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### FR-STO-005
**Statement:** Before anything the person wrote is deleted or replaced, the app asks, and the question names what would go. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T, S

#### FR-STO-006
**Statement:** When reading the records or a backup takes long enough to notice, the page shows its layout in grey until they are there; the app never waits longer than the reading does. · **Pri:** Should · **Target:** 1.0 · **Status:** implemented · **Verify:** T, S

#### FR-STO-007
**Statement:** Every released version opens the files of all earlier releases, and every record and total in them is what that release said it was. What it can't know, it asks. · **Pri:** Must · **Target:** every release · **Status:** implemented · **Verify:** T

#### FR-CPY-001
**Statement:** The main figure of a page and the line of a record, an asset or a debt can be copied as they are written on the screen, and the app says that it was done. · **Pri:** Should · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### FR-CPY-002
**Statement:** What is copied stays on this iPhone and expires after ten minutes, and nothing can be copied while the app is locked. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T, D

#### FR-BAK-001
**Statement:** Backups written by the web version and by the demo open without loss, and backups written here open there. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### FR-BAK-002
**Statement:** Before anything is restored, a preview shows what would be added, what would be replaced and which settings would change, and nothing is written until the person agrees. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T, S

#### FR-BAK-003
**Statement:** The Turkish words stored in a backup are separate from the labels on screen, so the app's language never changes a backup. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### FR-BAK-004
**Statement:** Damaged fields in a backup fall back to safe values, and the preview says how many were repaired. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

### 3.9 The water

#### FR-LAK-001
**Statement:** The goal lake fills the screen: the bottom is zero, a dotted line near the top is the goal price, and the water stands at the real percentage. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T, S

#### FR-LAK-002
**Statement:** The summary's lake card is full at everything owned, money in hand included; the water is net worth and the sky is what is missing, debt and money in hand below zero; if that is larger the card is empty and says so. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T, S

#### FR-LAK-003
**Statement:** The bowl gauge fills to the percentage of its inside height, full always means done, and it is never used for spending against a limit. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T, S

#### FR-LAK-004
**Statement:** When money goes into savings or a goal, one drop falls, lands at 380 ms with a sound, a light haptic and the numbers changing, and the water rests at its new level by 980 ms; a second tap finishes it at once, and nothing else plays it. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T, D

#### FR-LAK-005
**Statement:** The drop's sound is synthesised, shorter than 0.2 seconds, obeys the silent switch and has a setting. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T, D

### 3.10 Privacy and security

#### FR-SEC-001
**Statement:** An optional Face ID lock, off by default, covers the app until the person unlocks it, with the passcode as fallback. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T, D

#### FR-SEC-002
**Statement:** The app switcher shows a cover instead of amounts. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T, D

#### FR-SEC-003
**Statement:** The app makes no network call and links no third-party code. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

### 3.11 Outside the app

#### FR-WID-001
**Statement:** Home Screen and Lock Screen widgets show the goal, net worth and the next instalments, and hide amounts on a locked phone; the Lock Screen bowl shows no amounts at all. · **Pri:** Should · **Target:** 1.0 · **Status:** implemented · **Verify:** T, S, D

#### FR-INT-001
**Statement:** A record can be added from Shortcuts and Siri with an amount, a category and a kind, after the phone is unlocked. · **Pri:** Should · **Target:** 1.0 · **Status:** implemented · **Verify:** T, D

#### FR-NTF-001
**Statement:** Instalment reminders are off until switched on, arrive before the due day, show no amounts on the Lock Screen, and open Borç when they are tapped. · **Pri:** Should · **Target:** 1.0 · **Status:** implemented · **Verify:** T, D

#### FR-SHP-001
**Statement:** The store pack has Turkish text, a privacy policy and support drafts, review notes, and 6.9-inch pictures made from real captures. · **Pri:** Should · **Target:** 1.0 · **Status:** implemented · **Verify:** I

### 3.12 Stretch

#### FR-EXP-001
**Statement:** Transactions can be exported as CSV that opens correctly in a spreadsheet set to Turkish and can't carry a formula. · **Pri:** Could · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### FR-INF-001
**Statement:** The return can be shown after inflation, from a yearly figure the person types; the app never supplies one. · **Pri:** Could · **Target:** 1.0 · **Status:** deferred · **Verify:** T

#### FR-PAD-001
**Statement:** The app has a layout made for iPad. · **Pri:** Could · **Target:** 1.0 · **Status:** deferred · **Verify:** S

### 3.13 Quality

#### NFR-A11Y-001
**Statement:** Every pair of text and background the app draws passes 4.5:1, and every mark that carries meaning passes 3:1, in light and dark; CI fails otherwise. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### NFR-A11Y-002
**Statement:** Every screen works with VoiceOver, and the water's level is spoken as a number. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T, D

#### NFR-A11Y-003
**Statement:** Every screen can be read and used at the largest accessibility text size, with touch targets of at least 44 points. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T, S

#### NFR-A11Y-004
**Statement:** With Reduce Motion on, the signature moment is a crossfade and nothing moves across the screen. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### NFR-A11Y-005
**Statement:** Colour is never the only signal. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** S

#### NFR-I18N-001
**Statement:** The whole app is in Turkish, also on a phone set to another language, and CI fails on a text in any other language or on a text that is missing from the catalog. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### NFR-UX-001
**Statement:** Text states the number and stops: no praise, scolding or alarm, and no advice on what to buy or sell. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** I

#### NFR-UX-002
**Statement:** Every screen scores at least 16 of 20 in critique and in audit, with no Critical HIG finding, from reviewers who did not build it. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** I

#### NFR-BRD-001
**Statement:** The mark, wordmark, icon and gauge in the app are generated from the same source as the files in `brand/`, and CI fails if they differ. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

#### NFR-BRD-002
**Statement:** The symbols and scenes in the app are generated from the shapes in `scripts/art`; each is there for every category, kind of asset and empty page, none is larger than 30 KB, and none shows a water level. · **Pri:** Should · **Target:** 1.0 · **Status:** implemented · **Verify:** T, I

#### NFR-CI-001
**Statement:** The app builds in Swift 6 mode with no warnings, and every push to `night` runs the core, docs, contrast, text and brand checks on Linux and the build and tests on iOS. · **Pri:** Must · **Target:** 1.0 · **Status:** implemented · **Verify:** T

## Backlinks
<!-- backlinks:start -->
- [Changelog](../../CHANGELOG.md)
- [Contributing](../../CONTRIBUTING.md)
- [Bütçem Evde](../../PRODUCT.md)
- [Documentation map](../README.md)
- [Architecture](../architecture/ARCHITECTURE.md)
- [Exact decimals, and a small JSON reader of our own](../architecture/adr/0011-exact-numbers-and-our-own-json.md)
- [Shown numbers round half away from zero, and we write them ourselves](../architecture/adr/0012-rounding-half-away.md)
- [The keypad's own separator is trusted, anything else must have one meaning](../architecture/adr/0013-reading-typed-numbers.md)
- [Every purchase keeps its own rate, and an unknown rate is said, not guessed](../architecture/adr/0014-purchases-keep-their-rate.md)
- [One backup format for three apps, read forgivingly, restored by merging](../architecture/adr/0015-backup-and-restore.md)
- [The ledger file is never overwritten unless it was read](../architecture/adr/0016-the-ledger-file.md)
- [Widgets get a small file that follows the calendar](../architecture/adr/0017-the-widgets-snapshot.md)
- [Income reaches net worth through "Eldeki para"](../architecture/adr/0019-money-in-hand.md)
- [Our own secondary text colour, and a colour for text on göl](../architecture/adr/0020-two-more-colour-tokens.md)
- [The drop plays only where water rises in front of the person](../architecture/adr/0021-what-plays-the-drop.md)
- [Text on a lake stays where it is and changes colour at the waterline](../architecture/adr/0022-text-on-the-lake.md)
- [Deleting a record doesn't ask, it can be undone](../architecture/adr/0023-delete-without-asking.md)
- [The first version is portrait only](../architecture/adr/0024-portrait-only.md)
- [What "Eldeki para" does where the rule is silent](../architecture/adr/0028-money-in-hand-the-open-questions.md)
- [The drip starts softer than the sketch, and is on by default](../architecture/adr/0030-the-drip.md)
- [The lock opens on a phone that has no passcode](../architecture/adr/0080-a-phone-without-a-passcode-opens.md)
- [A locked phone hides widget amounts as far as iOS lets one extension do it](../architecture/adr/0090-what-a-locked-phone-shows.md)
- [Siri and Shortcuts add records through the app's own model](../architecture/adr/0100-siri-uses-the-apps-model.md)
- [One reminder for each day with instalments, without amounts or names](../architecture/adr/0101-reminders-without-names.md)
- [Aylar, the months](../design/screens/aylar.md)
- [Borç, instalments and loans](../design/screens/borc.md)
- [Forms, new record to goal](../design/screens/forms.md)
- [Hedef, the goal lake](../design/screens/hedef.md)
- [Özet, the summary](../design/screens/ozet.md)
- [Settings, backup, restore and the lock](../design/screens/settings-restore-lock.md)
- [Empty, sample, problems and undo](../design/screens/states.md)
- [Widgets](../design/screens/widgets.md)
- [Yatırım, the investments](../design/screens/yatirim.md)
- [Brand drawings, the bowl and the drip](../implementations/2026-12-30-brand-and-sound.md)
- [Launch options, pictures, audits and the no-network check](../implementations/2026-12-30-ci-and-pictures.md)
- [The transactions as a table for a spreadsheet](../implementations/2026-12-30-csv-table.md)
- [Colours, the contrast check, shared parts and the screen briefs](../implementations/2026-12-30-design-foundations.md)
- [Forms, settings, restore, the lock and the states](../implementations/2026-12-30-forms-settings-lock.md)
- [Hedef, the lake and the signature moment](../implementations/2026-12-30-goal-lake.md)
- [MoneyCore, the rules without an interface](../implementations/2026-12-30-moneycore.md)
- [The night build, plan](../implementations/2026-12-30-night-plan.md)
- [New records end a year ahead, old ones keep their date](../implementations/2027-01-01-date-limit.md)
- [Income reaches net worth through "Eldeki para"](../implementations/2027-01-01-eldeki-para.md)
- [TestFlight without a Mac, and one name for the source of the rules](../implementations/2027-01-01-testflight.md)
- [Continuous integration](../process/CI.md)
- [Reviews of the first version](../reviews/2026-12-30-reviews.md)
- [Reviews of the new design](../reviews/2026-12-31-reviews.md)
- [Roadmap](../roadmap/ROADMAP.md)
- [Test strategy](../testing/TEST-STRATEGY.md)
- [Requirements traceability (generated)](../testing/TRACEABILITY.md)
<!-- backlinks:end -->
