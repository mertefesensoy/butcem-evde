# 2027-01-01 — Ready for the App Store

**Status:** In progress
**Branch:** `agent/store-ready`

---

## 1. Problem / Motivation

Build 1 is in TestFlight ([run 53099116798](https://github.com/mertefesensoy/butcem-evde/actions/runs/53099116798)), and the owner wants to submit the app. Still missing: pictures that explain the app in a search result, public pages for privacy and support, the publisher's details, a build that Apple accepts for the store, and one sheet with every field of App Store Connect. Testing also showed that a record can be dated far into the future by a slip of the date wheel.

**The owner's answers (1 January 2027):** support address `sensoymertefe@gmail.com`, approved for the app, the pages and the repository; pages on GitHub Pages from this repository; free; all countries; publisher Mert Efe Şensoy.

**The owner's statement (1 January 2027):** "I tested build 1 on my own iPhone and everything works." It is recorded as the owner's words. Nobody listed which functions were tried, so it verifies no single one of them.

## 2. What Changed

Filled in as the work lands.

| File | Change |
|------|--------|

## 3. Implementation Approach

The plan, in order.

1. **The pipeline first.** A throwaway strip proves that VectorCraft places a simulator capture in a drawing, crops panels at 1320 × 2868 and 1206 × 2622 without alpha, and gives the same bytes twice.
2. **Three compositions** as VectorCraft drafts, each shown at full size and at search size (the first three panels at about 9%). One is "Damlaya damlaya", described by the owner. **Gate: the owner picks.**
3. **Beside it, while the owner looks:** the date limit in `MoneyCore` with tests; support address, publisher and date in the app and the texts; `testflight.yml` with a choice; the two pages as HTML made from `store/legal`; `store/SUBMIT.md`.
4. **The set.** Five or six panels from one drawing. A script checks contrast, overflow, seams, corners and every number. A reviewer who drew nothing scores it, and the findings are fixed or listed. **Gate: the owner approves the final set.**
5. **The pages.** **Gate: the owner's yes before anything is published.** Then both addresses are opened without signing in.
6. **Full CI** on the last commit, and a pull request into `main`. **Gate: the owner's yes before the merge.**

## 4. Mathematical / Statistical Details

Filled in with the work: panel geometry, contrast, and the date limit.

## 5. Design Decisions

| Decision | Alternatives considered | Why this one |
|----------|------------------------|--------------|
| Screens are simulator captures, placed in the drawing | Screens drawn again in VectorCraft, as Valentine has them | This app has captures of every screen from CI. They show the real type and the real numbers, and nothing can drift |
| In store pictures the water may rise without being a number | Water only at true levels, as in the app | The owner asked for it in words: "the water rises from panel to panel until it is full". The rule of `DESIGN.md` stays for the app. Every lake inside a phone stands at its true level |

## 6. Verification

- [ ] `node scripts/store/check.mjs --final`
- [ ] The store pictures' own check, with planted mistakes
- [ ] Full CI on the last commit

## 7. Related Docs

- [Store pack](../../store/README.md)
- [TestFlight without a Mac](2027-01-01-testflight.md)
- [Design system](../../DESIGN.md)
