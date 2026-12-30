---
id: IMPL-2026-12-30-review-fixes
title: Fixes after the design review and the attack with extreme data
status: in-progress
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SRS, DESIGN-RULES]
---

# 2026-12-30 — Fixes after the design review and the attack with extreme data

**Status:** Built and tested with Xcode 27.2, except what section 6 leaves open. Five screens still need their audit at the largest text, and nothing ran on a real iPhone.
**Branch:** `agent/join`

---

## 1. Problem / Motivation

Two agents who built none of the screens reviewed them: one against design rules, one with extreme data (long names, millions, wrong years, the largest text). This record covers the findings on Özet, Aylar, Yatırım, Borç, the shared rows and the core. The findings on Hedef, the widgets, the forms and Ayarlar are in [their](2026-12-30-goal-lake.md) [own](2026-12-30-widgets-siri-reminders.md) [records](2026-12-30-forms-settings-lock.md).

The first full run of the interface tests found one more: on iOS 27.2 a text field with its own prompt has no name for VoiceOver.

## 2. What Changed

| File | Change |
|------|--------|
| `App/Forms/AmountField.swift`, `FormRows.swift`, `CategoryPage.swift`, `App/Goal/AddMoneySheet.swift` | Every text field gets an explicit accessibility label. |
| `Shared/Design/Style.swift` | `stacksRows`: name and amount stand under each other from xxLarge on, not only at the accessibility sizes. |
| `App/Debts/DebtsScreen.swift` | Loans stand above the card's month plan; a footer says that a due date counts as paid; at the largest sizes "TL" may go to the next line. |
| `App/Months/MonthsScreen.swift`, `MoneyCore/Months.swift` | `monthsToList` leaves out empty months after today and in years without records. |
| `App/Months/MonthScreen.swift`, `App/Investing/HoldingRow.swift` | Rows that open a form have the colour of a button; the share of a gain stands under it. |
| `App/Investing/InvestingScreen.swift` | The holdings come before the progress towards the asset targets, which has a clearer title. |
| `App/Summary/YearComparison.swift`, `TwelveMonthsChart.swift` | The year table becomes a list from xLarge on; the line under the chart keeps its height. Under the bars only every second month is named, also on iOS 27.2. |
| `App/Summary/NetWorthLake.swift` | At the accessibility sizes the card's surface runs through neither text. |
| `App/Intents/AddRecordIntent.swift`, `App/SipApp.swift` | iOS is told the categories at launch and when they change; an amount from 10^16 on gets the message for large numbers. |
| `MoneyCore/NumberFormat.swift`, `WidgetSnapshot.swift` | A share above zero is never written as zero; the widget keeps ten places so that it reads the same as the app. |

## 3. Implementation Approach

- **Widths.** The reviewer estimated the width of every row at each text size. An amount is laid out first and never breaks, so the name gets the rest. At xxxLarge that rest is less than one word. Stacking two steps earlier removes the case instead of shrinking the text.
- **`Ledger.monthsToList(today:)`** takes the day and returns the months of `months(today:)` that have records, plus the empty months up to today in years that have a record and in this year. Nothing that has a record is ever left out.
- **`ClearOfTheWaterline`** places two texts on the lake. Contract: given their heights and the level, it returns the height of the card and where each text starts; no text meets the surface, the order stays, and the level is never touched. It compares three ways (one text on each side, both under water, both in the sky) and takes the lowest card.
- **`tellsSiriTheCategories`** calls `updateAppShortcutParameters()`, which [Apple asks for](https://developer.apple.com/documentation/appintents/appshortcutsprovider/updateappshortcutparameters()) whenever the values in a phrase change. iOS gets the names of the categories, never an amount; the privacy policy says so.
- **`NumberFormat.progress(_:)`** writes one decimal place as before. If that would be `%0,0` for a share above zero, it takes the smallest number of places, from two to six, that shows something.

## 4. Mathematical / Statistical Details

Let r be saved / price. The percentage is 100r, rounded half away from zero to p places. p = 1, unless that gives 0 while r > 0; then p is the smallest number from 2 to 6 for which the result is above 0. Below 0,0000005% it still says `%0,0`. Example: 300 of 900.000 is r = 0,000333…, 100r = 0,0333…, one place gives 0,0, two places give `%0,03`.

The widget stores r cut to ten places. A rounding limit with p ≤ 6 is a multiple of 5·10⁻⁹ in r, which has nine places, so cutting at ten never moves r across a limit, and both show the same text.

For the lake card let L be the level, a and b the heights of the two texts, 16 the edge, 24 the gap and 8 the clearance. One text on each side needs the height max((a + 24) / (1 - L), (b + 24) / L); both under water need (a + b + 48) / L; both in the sky (a + b + 48) / (1 - L). Because L or 1 - L is at least one half, the lowest of the three is at most 2(a + b + 48).

## 5. Design Decisions

| Decision | Alternatives considered | Why this one |
|----------|------------------------|--------------|
| "%0,03" for the first money saved | "%0,1'den az" as the reviewer suggested; rounding up to 0,1 | It is the true number and needs no new wording. |
| Leave far empty months out of the list | A limit on the dates a form accepts | Old backups can hold any date, and the list must work with them too. |
| Loans above the month plan | Show twelve months and a button "Tümü" | One change of order, no new control. The plan's rows stay complete. |

## 6. Verification

- [x] `node scripts/docs/check-docs.mjs`, `scripts/strings/build.mjs`, `scripts/design/texts.mjs` and `check-contrast.mjs` pass.
- [x] CI, MoneyCore: `aHundredPercentMeansDone`, `aRecordFarAway`, `aRecordInAWrongYearIsOneRow`, `theWidgetsLevelReadsAsInTheApp`.
- [x] CI, app tests: `LakeCardTests`, `IntentTests`.
- [x] CI, interface tests: `FormsTests` and `SettingsTests` find the fields by their names. All three in [run 52715070603](https://github.com/mertefesensoy/sip/actions/runs/52715070603).
- [x] Borç at the largest text looked at from top to end, in the recording of [run 52707617621](https://github.com/mertefesensoy/sip/actions/runs/52707617621) (iOS 27.2): every name and amount is whole.
- [x] Özet on iOS 27.2 at normal text: every second month under the bars has a name ([run 52730900202](https://github.com/mertefesensoy/sip/actions/runs/52730900202), third page of `ozet`).
- [x] The restore preview says "Bu geri alınamaz. Önce yedek alabilirsin.", and in Ayarlar the names of the three figures that open a form are teal (audits and their pages of `yedek-yukle` and `ayarlar`, [run 52826399575](https://github.com/mertefesensoy/sip/actions/runs/52826399575)). Both reviewers of the evening of 30 December asked for these two.
- [x] The selected tab on Özet has the neighbours' colour, as on Hedef: with the lake card under the tab bar, "Özet" was about 4.2:1 (`onlyTheTabsOverWaterHaveTheNeighboursColour`, and the pages of Özet in [run 52826399575](https://github.com/mertefesensoy/sip/actions/runs/52826399575)). Found by an independent reviewer on 30 December.
- [ ] The same at the largest text: no month has a name. The recording of [run 52707617621](https://github.com/mertefesensoy/sip/actions/runs/52707617621) showed all twelve over each other, because Swift Charts ignores `AxisMarks(values:)` for names there. iOS 26.5 doesn't, so the pictures had been right. The label now asks for itself whether its month is one of the chosen.
- [ ] On a device: VoiceOver says "Tutar" in Yeni kayıt. Siri understands "Bütçem Evde ile Market ekle".

## 7. Related Docs

- [Özet](../design/screens/ozet.md), [Aylar](../design/screens/aylar.md), [Yatırım](../design/screens/yatirim.md), [Borç](../design/screens/borc.md)
- [Shared design rules](../design/README.md)
