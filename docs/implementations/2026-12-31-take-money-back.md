---
id: IMPL-2026-12-31-TAKE-MONEY-BACK
title: 2026-12-31 — An amount just added to a goal can be taken back
status: implemented
date: 2026-12-31
owner: Mert Efe Şensoy
related: [SRS, ADR-0021, ADR-0025, SCREEN-HEDEF, SCREEN-STATES]
---

# 2026-12-31 — An amount just added to a goal can be taken back

**Status:** Implemented
**Branch:** `agent/undo-money`, cut from `agent/design-lift`. Merge it after `agent/ayrintilar-hang`, because both change `App/Goal/GoalScreen.swift`

---

## 1. Problem / Motivation

The [second review](../reviews/2026-12-30-reviews.md) found that a wrong amount added to a goal can't be undone (finding 3). For the main goal the way back is hard to find: the money sits in an asset "Birikim" on another page, and its quantity has to be worked out by hand. Every deletion already has "Geri al" (FR-STO-004). The one action the whole app is built around doesn't.

**Plan, 12:14**

1. `AppModel.addMoney(_:to:)` saves the amount and remembers the records as they were. Any other saved change forgets that, so that taking the amount back can never take something else with it.
2. The bar that offers a deleted record offers this too: "5.000 TL eklendi", "Geri al". Same place, same ten seconds, same shake.
3. It appears when the drop lands, not when the amount is saved: a sheet still covers the lake then.
4. `GoalScreen.swift` changes in two places only, `save` and `letTheDropFall`.
5. Tests on the model for the way back, for what forgets it, for the order with deletions and for a full disk. One interface test on the lake.

## 2. What Changed

| File | Change |
|------|--------|
| `App/Model/AppModel.swift` | `addMoney`, `offerAddition` and `undoLast`; every other saved change forgets the addition |
| `App/States/Undo.swift` | The bar, the shake and the three-finger swipe undo an addition as well as a deletion |
| `App/Goal/GoalScreen.swift` | `save` uses `addMoney`; the landing drop starts the offer and VoiceOver's sentence ends with "Geri alabilirsin." |
| `AppTests/ModelTests.swift`, `UITests/GoalTests.swift` | Four tests on the model, one on the lake |
| `Strings/goal.json`, `Strings/states.json` | The new texts |
| `docs/srs/SRS.md` | FR-GOL-005 |
| `docs/design/screens/hedef.md`, `states.md`, `docs/reviews/2026-12-30-reviews.md` | Say how it is now |

## 3. Implementation Approach

`AppModel.Addition` holds the amount and the whole ledger from before. Taking it back saves that ledger. This is exact for both kinds of goal, also when the money made the asset "Birikim" and when it recorded a purchase with today's date. A copy costs next to nothing, because Swift shares the arrays until one of them changes.

**The invariant:** the addition exists only while it is the last saved change. `save` is the one way to the disk, and it forgets the addition after every success. `addMoney` sets it again after its own.

**Order with deletions:** an addition is always newer than every deletion that is still in the list, because a deletion is a saved change too. So `undoLast` takes the addition first and needs no common list.

## 5. Design Decisions

- **Not a `Ledger.Deletion`.** Those put one record back among others that may have changed since. An amount can't be taken back that way without a guess: the asset may have been edited or sold.
- **The offer starts at the landing.** With the saving, the ten seconds would run while the sheet still closes, and the bar would appear beside numbers that are still the old ones.
- **If the person leaves Hedef in the 0.4 seconds before the landing,** the bar doesn't come. Shaking the phone still takes the money back.
- **The bar lies over "Para ekle" for ten seconds.** Its usual place on every page, against a button that is needed again soon only by somebody who adds two amounts in a row. They can scroll. The pictures have to show whether that is good enough.
- **No question before it.** Nothing is lost that can't be typed again.

## 6. Verification

- [x] iOS: the four new tests in `ModelTests`, `testAddedMoneyCanBeTakenBack` ([run 53007219311](https://github.com/mertefesensoy/sip/actions/runs/53007219311))
- [x] Its picture "hedef-eklendi", looked at (the same run): "5.000 TL eklendi" and "Geri al" stand where "Para ekle" was, and the lake is at %44,5
- [x] Mutation check, on the throwaway branch `probe/app-mutations` ([run 53022210311](https://github.com/mertefesensoy/sip/actions/runs/53022210311)): without `forgetAddition()` in `save`, `takingMoneyBackNeverTakesAnythingElse` and two others fail; so does a test for each of three more guards: forgetting it when other records are shown, taking money back before an older deletion, and offering an undo again that couldn't be saved
- [x] The same guard for the sample. No test noticed when it was gone (the same run), so I wrote `addedMoneyInTheSampleIsForgottenToo`, which does ([run 53027589710](https://github.com/mertefesensoy/sip/actions/runs/53027589710))
- [x] Reviewed by somebody who built none of it ([reviews](../reviews/2026-12-31-reviews.md))

## 7. Related Docs

- [Hedef](../design/screens/hedef.md)
- [Empty, sample, problems and undo](../design/screens/states.md)
- [Para ekle is a form like the others](2026-12-31-para-ekle.md)
