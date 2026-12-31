---
id: IMPL-2026-12-30-moneycore
title: MoneyCore, the rules without an interface
status: implemented
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SRS, ARCHITECTURE, ADR-0002, ADR-0010, ADR-0011, ADR-0012, ADR-0013, ADR-0014, ADR-0015, ADR-0016, ADR-0017]
---

# 2026-12-30: MoneyCore, the rules without an interface

**Status:** Complete. `MoneyCore` is green on Linux and on the Mac.
**Branch:** `agent/core`

---

## 1. Problem / Motivation

The demo's rules are right, but its core has six defects that the owner found by reading it: a dollar asset's cost at today's rate, `12.345` read as twelve thousand, money in `Double`, labels that are also the stored words, a restore without a preview, and a data file without a protection class. The screens need a core without them, and four agents build on its public API tonight.

## 2. What Changed

| File | Change |
|------|--------|
| `Packages/DemoDefects` | Proves the six defects against the demo's untouched files, and that the demo and `MoneyCore` open each other's backups |
| `Exact.swift` | `Decimal` from text and back, rounding, stored averages |
| `Day.swift` | `Language`, `Day`, `Month`, durations |
| `Words.swift` | The stored Turkish words as enums, categories, text limits |
| `Ledger.swift`, `Asset.swift` | The records, purchases as lots, changing and undoing |
| `Holdings.swift`, `Months.swift`, `Debts.swift`, `Goals.swift` | The calculations |
| `Water.swift` | Levels of the lakes and bowls |
| `NumberInput.swift`, `NumberFormat.swift` | Typed text to number, number to text |
| `JSON.swift`, `Backup.swift`, `RestorePlan.swift` | The shared file, and what restoring it would do |
| `Files.swift`, `LedgerStore.swift`, `WidgetSnapshot.swift` | The ledger's file and the widgets' file |
| `Sample.swift` | The sample ledger |
| `App/Model/AppModel.swift` | What every screen shares: changes, problems, undo, sample, backup, today |
| `App/Model/DeviceSettings.swift` | Lock, sound and reminders, in `UserDefaults` |
| `App/Model/BackupDocument.swift`, `FollowsSystem.swift` | The file for `fileExporter`; midnight, return and unlock |

The Swift files without a folder are in `Packages/MoneyCore/Sources/MoneyCore`.

## 3. Implementation Approach

1. **Prove the defects first.** `Packages/DemoDefects` compiles the demo's own files through a symlink. Each test states the right behaviour inside `withKnownIssue`, so it passes only while the demo is wrong.
2. **Port the rules with their tests.** Every test of the demo's `HesapTests` has a test here with the same numbers, except `testWebYedekDosyasi`, which needs a private file; `web-sample.json` takes its place.
3. **Values, not services.** A `Ledger` is a value. Every figure is a function of the ledger and a `Day`; the core never reads the clock.
4. **One way in, one way out.** Text becomes a number only in `Decimal(exact:)` and `NumberInput`, and text again only in `exactText` and `NumberFormat`.
5. **Write first, then show.** `AppModel.change` edits a copy, saves it, and replaces the visible ledger only when the save succeeded.

### Contracts worth knowing

| Function | In | Out | Holds |
|----------|----|-----|-------|
| `Backup.read(_:today:)` | A file, a day for unreadable dates | Ledger, repairs, whether it has settings | The same file gives the same result, ids included |
| `RestorePlan.applied(to:)` | The ledger as it is then | The merged ledger | Deletes nothing |
| `LedgerStore.save(_:)` | A ledger | Nothing, or a `StorageProblem` | Without a successful `load` it never writes |
| `Asset.applying(_:today:)` | What the form holds | The asset | Unchanged form, unchanged asset |
| `NumberInput.read(_:)` | Typed or pasted text | A number, or why not | Never a guess between two readings |

## 4. Mathematical / Statistical Details

- **Lira cost of an asset** = Σ over its lots of quantity × unit price × rate. The rate is 1 for a lira asset. One missing rate makes the sum unknown.
- **Average cost** after a purchase = (old quantity × old average + new quantity × price) ÷ new total quantity, stored with 15 significant digits.
- **Lots are accepted** when their quantities add up exactly to the asset's quantity, and |Σ quantity × price − quantity × average| ≤ 10⁻⁸ × quantity × average. The tolerance covers the rounded average.
- **Shrinking** from Q to q: each lot's quantity × q ÷ Q. The last lot takes the remainder, so the sum is exactly q.
- **Lira return** = Σ (value − cost + dividends) over the assets whose cost and today's rate are known.
- **Paid instalments** = how many payment days are on or before today. Payment i is i months after the first, on the same day, or on the month's last day when it is shorter.
- **Time left** = ⌈(price − saved) ÷ monthly saving⌉ months. The month it is reached is this month plus that.
- **Savings rate** = (income − spending) ÷ income. Without income there is none.
- **Water**: goal = saved ÷ price; summary = net worth ÷ owned; plan = paid ÷ count. Drawn between 0 and 1, and exactly 1 only when the true share is at least 1.
- **Net worth on a later day**, for widgets = owned − owed after day 62 − instalments between that day and day 62.

## 5. Design Decisions

| Decision | Record |
|----------|--------|
| Three type names longer than in the brief | [ADR-0010](../architecture/adr/0010-names-that-dont-collide.md) |
| `Decimal`, and our own JSON reader | [ADR-0011](../architecture/adr/0011-exact-numbers-and-our-own-json.md) |
| Half away from zero, everywhere | [ADR-0012](../architecture/adr/0012-rounding-half-away.md) |
| Which separator is trusted | [ADR-0013](../architecture/adr/0013-reading-typed-numbers.md) |
| Purchases with rates, and what "unknown" does | [ADR-0014](../architecture/adr/0014-purchases-keep-their-rate.md) |
| The backup, repairs, restoring by merging | [ADR-0015](../architecture/adr/0015-backup-and-restore.md) |
| When the ledger file may be written | [ADR-0016](../architecture/adr/0016-the-ledger-file.md) |
| What widgets may know | [ADR-0017](../architecture/adr/0017-the-widgets-snapshot.md) |

### The demo's names and ours

| Demo | Here |
|------|------|
| `Veri` | `Ledger` |
| `Islem`, `IslemTuru` | `LedgerTransaction`, `TransactionKind` |
| `gider`, `gelir`, `yatirim`, `satis`, `transfer`, `devir` | `spending`, `income`, `investment`, `sale`, `transfer`, `carryOver` |
| `Varlik`, `VarlikTuru`, `ParaBirimi` | `Asset`, `AssetKind`, `Currency` |
| `adet`, `ortMaliyet`, `fiyat`, `fiyatGunu` | `quantity`, `averageCost`, `price`, `priceDay` |
| `temettu`, `hedefte` | `dividends`, `inGoalAccount` |
| `alimEklenmis(adet:fiyat:)` | `adding(_ lot:)` |
| `Borc`, `BorcTuru`, `BorcDurumu` | `Debt`, `DebtKind`, `DebtStatus` |
| `taksitSayisi`, `aylik`, `ilkOdeme` | `count`, `monthly`, `firstPayment` |
| `odenen`, `kalanTaksit`, `kalanTutar` | `paid`, `remaining`, `remainingAmount` |
| `Ayar` | `LedgerSettings` and the main `Goal` |
| `dolar`, `varlikHedefi` | `dollarRate`, `assetTarget` |
| `hedefAdi`, `hedefFiyati`, `hedefAylik`, `hedefKatki` | `Goal.name`, `price`, `monthlySaving`, `saved` |
| `Gun`, `Ay` | `Day`, `Month` |
| `deger`, `maliyet`, `kar`, `karOrani` | `Holding.value`, `cost`, `gain`, `gainRatio` |
| `netVarlik(bugun:)`, `kalanBorc(bugun:)` | `netWorth(today:)`, `remainingDebt(today:)` |
| `kartPlani(bugun:)` | `debtOverview(today:).cardPlan` |
| `aylar`, `son12`, `yillar`, `kategoriler` | `months`, `lastTwelveMonths`, `years`, `categories` |
| `AyOzeti`, `YilOzeti`, `KategoriOzeti` | `MonthSummary`, `YearSummary`, `CategoryTotal` |
| `sure(kalan:aylik:)` | `GoalProgress.timeLeft(saving:)` |
| `Bicim.oku` | `NumberInput.read` |
| `Bicim.tam`, `tl`, `kurus`, `adet`, `fiyat`, `yuzde` | `NumberFormat.whole`, `lira`, `twoPlaces`, `quantity`, `price`, `percent` |
| `portfoy`, `portfoyGetirisi` | `portfolio`, `totalReturn` |
| `hedefKalan`, `hedefOrani` | `GoalProgress.remaining`, `ratio` |
| `kategoriOnerileri` | `suggestedCategories(for:)` |
| `Veri.ornek(bugun:)` | `Ledger.sample(today:language:)` |
| `Depo` | `LedgerStore` (the file) and `AppModel` (the screen's side) |
| `degistir`, `ornegiAc`, `ornegiKapat` | `change`, `openSample`, `closeSample` |
| `yedek`, `coz`, `birlestir` | `Backup.write`, `Backup.read`, `RestorePlan` |

## 6. Verification

- [x] `swift test --package-path Packages/MoneyCore` on Linux, golden numbers included: 117 tests ([run](https://github.com/mertefesensoy/sip/actions/runs/52682684242))
- [x] `swift test --package-path Packages/DemoDefects` on Linux: the six defects are real, and both cores open each other's backups (same run)
- [x] `ModelTests` in the iOS simulator, the first ten tests ([run](https://github.com/mertefesensoy/sip/actions/runs/52680527913))
- [x] `repairsAreToldOnce`, written after that run, passes ([run 52715070603](https://github.com/mertefesensoy/sip/actions/runs/52715070603))
- [x] Eleven guards of the core have been seen to fail (below)
- [x] The web version's own code opens `sample.json` and gets a net worth of 214.400 and a debt of 70.100. Run by hand with Node on 2026-12-30; the script isn't in the repository, its output is `sample-through-web.json`

**Not verified:**

- **The core's tests on Apple's Foundation.** They run on Linux only. The iOS job compiles the core and runs `AppTests`, where `ModelTests` uses the store and the backup in a real folder, but not the 117 tests of the package. `Decimal` and the file errors come from a different Foundation there.
- **On a phone:** that iOS really refuses the ledger while the phone is locked, that it loads after unlocking, and that a new day is noticed at midnight. In tests these are simulated errors and a changed clock.

### Mutation checks

The guards were broken in three commits on `agent/core`, five, six and then one at a time, and each commit was reverted by the next one. "Caught by" comes from reading which expectation failed; it names the test closest to the rule, and several broke others too.

| Guard | Broken how | Caught by |
|-------|-----------|-----------|
| Rate missing, no purchases known | Cost 0 instead of unknown | `aMissingPurchaseRateIsNeverGuessed` |
| Rate missing on one purchase | That purchase skipped | `onePurchaseWithoutARateMakesTheCostUnknown` |
| The keypad's own separator | Rule 1 of ADR-0013 switched off | `twelveAndABitIsNeverTwelveThousand` |
| Two possible readings | The larger one taken | `whatCouldBeAThousandTimesMoreIsAnError` |
| Unreadable file never overwritten | Saving allowed after a failed load | `aDamagedFileIsNeverOverwritten`, `aLockedPhoneIsNotADamagedFile`, `aNewerFileIsNeverOverwritten` |
| A file that appears after "no file" | Not checked before the first write | `aFileThatAppearsLaterIsNotOverwritten` |
| The original kept before a repair | Not kept | `theOriginalIsKeptBeforeARepairIsWritten` |
| Only `surum` 1 is opened | Any version accepted | `onlyVersionOneIsOpened` |
| We write `surum` 1 | 2 written | `theFileIsExactlyThis`, `theDemoOpensOurBackup` |
| What a backup doesn't say erases nothing | A missing dollar rate replaces ours | `whatTheFileDoesntSayErasesNothing` |
| Full means done | 1 drawn when the nearest `Double` is 1 | **Nothing, at first.** `aHairBelowTheGoalIsNotFull` was written for it, and caught it |

Runs: [five guards](https://github.com/mertefesensoy/sip/actions/runs/52681992439), [six guards, five caught](https://github.com/mertefesensoy/sip/actions/runs/52682189631), [the lake again, caught](https://github.com/mertefesensoy/sip/actions/runs/52682456896).

The guards in `App/Model` were not broken on purpose: each try costs a macOS run.

## 7. Related Docs

- [SRS](../srs/SRS.md)
- [Architecture](../architecture/ARCHITECTURE.md)
- [Screens' states](../design/screens/states.md)
- [ADR-0002](../architecture/adr/0002-moneycore-and-english-names.md)
