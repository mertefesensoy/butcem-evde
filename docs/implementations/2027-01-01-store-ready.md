# 2027-01-01 — Ready for the App Store

**Status:** In progress
**Branch:** `agent/store-ready`

---

## 1. Problem / Motivation

Build 1 is in TestFlight ([run 53099116798](https://github.com/mertefesensoy/butcem-evde/actions/runs/53099116798)), and the owner wants to submit the app. Still missing: pictures that explain the app in a search result, public pages for privacy and support, the publisher's details, a build that Apple accepts for the store, and one sheet with every field of App Store Connect. Testing also showed that a record can be dated far into the future by a slip of the date wheel.

**The owner's answers (1 January 2027):** support address `sensoymertefe@gmail.com`, approved for the app, the pages and the repository; pages on GitHub Pages from this repository; free; all countries; publisher Mert Efe Şensoy.

**The owner's statement (1 January 2027):** "I tested build 1 on my own iPhone and everything works." It is recorded as the owner's words. Nobody listed which functions were tried, so it verifies no single one of them.

## 2. What Changed

| File | Change |
|------|--------|
| `scripts/store/art/` | New: draws the six rooms, crops the pictures, and checks them. `rooms.mjs` is the drawing, `kit.mjs` its tools, `build.mjs` the builder and the check, `letters.json` Gabarito's outlines, `read.ps1` reads numbers back out of a picture |
| `store/art/`, `store/captures/`, `store/numbers.json`, `store/screenshots/` | The drawing, the app's screens in it, every number in them, and the pictures in two sizes. The six plain captures are gone |
| `Packages/MoneyCore/Tests/MoneyCoreTests/StorePictureTests.swift` | New: works out every one of those numbers from the sample |
| `scripts/store/pages/`, `store/pages/` | New: the privacy and support pages, made from `store/legal/` |
| `store/legal/*.tr.md`, `App/Settings/PrivacyPolicy.swift` | Support address, publisher, date; no longer a draft |
| `App/Settings/SettingsScreen.swift`, `AppTests/SettingsTests.swift` | The row "Destek" shows the address and opens the Mail app |
| `.github/workflows/testflight.yml` | A choice: internal test (default) or App Store |
| `.github/workflows/ci.yml` | The store texts are checked with `--final`; the pictures and the pages are checked too |
| `store/SUBMIT.md`, `scripts/store/check.mjs` | New: the sheet for App Store Connect, and the check that its texts are the ones in the files |
| `store/review-notes.md`, `store/README.md`, `MORNING.md`, `DESIGN.md`, `CHANGELOG.md` | Brought up to date |
| The date limit | Has its own [record](2027-01-01-date-limit.md) |

## 3. Implementation Approach

The plan, in order.

1. **The pipeline first.** A throwaway strip proves that VectorCraft places a simulator capture in a drawing, crops panels at 1320 × 2868 and 1206 × 2622 without alpha, and gives the same bytes twice.
2. **Three compositions** as VectorCraft drafts, each shown at full size and at search size (the first three panels at about 9%). One is "Damlaya damlaya", described by the owner. **Gate: the owner picks.**
3. **Beside it, while the owner looks:** the date limit in `MoneyCore` with tests; support address, publisher and date in the app and the texts; `testflight.yml` with a choice; the two pages as HTML made from `store/legal`; `store/SUBMIT.md`.
4. **The set.** The owner picked "Evin içi" on 1 January 2027, with nothing to change: a house cut open, one room per picture. Six panels from one drawing. A script checks contrast, overflow, seams, corners and every number. A reviewer who drew nothing scores it, and the findings are fixed or listed. **Gate: the owner approves the final set.**
5. **The pages.** **Gate: the owner's yes before anything is published.** Then both addresses are opened without signing in.
6. **Full CI** on the last commit, and a pull request into `main`. **Gate: the owner's yes before the merge.**

## 4. Mathematical / Statistical Details

**Panels.** One drawing, 1320 units wide per panel with 60 between two of them, so panel *i* starts at 1380 · *i*. The 6.9-inch pictures are crops of 1320 × 2868 at scale 1. The 6.3-inch ones are 1206 × 2622 at scale 1206 / 1320 = 0.9136; they show the full width and 2622 / 0.9136 = 2869.9 units of height, 1 more at the top and bottom than a panel.

**Contrast** is WCAG's: (L₁ + 0.05) / (L₂ + 0.05) with the relative luminance L of the two colours. It is measured in the finished picture: every pixel around a text has to be the text's colour, its ground, or a mix of the two. The lowest is 5.4 : 1.

**Levels outside the screens.** A jar's water stands at paid / all of its inside height (4/9, 2/6, 11/24), the kitchen bowl's at 36.6% of its inside height. The lake beside the phone in picture 2 has the same water line as the screen: a row *r* of the capture lies at 800 + (*r* − 156) · 828 / 1320.

**Numbers** are compared twice: with what MoneyCore calculates, and with what Windows' text recognition reads in the finished pictures at three sizes. A number counts as there when one reading has it, and as one too many when two agree on it.

## 5. Design Decisions

| Decision | Alternatives considered | Why this one |
|----------|------------------------|--------------|
| Screens are simulator captures, placed in the drawing | Screens drawn again in VectorCraft, as Valentine has them | This app has captures of every screen from CI. They show the real type and the real numbers, and nothing can drift |
| "Evin içi" | "Damlaya damlaya", one lake that rises through all panels; "Çamaşır ipi", the screens on a washing line over the lake ([drafts](../design/directions/store)) | The owner picked it. It says "home" fastest in a search result |
| Picture 6 shows the list of months on a locked door | The app's lock screen, as in the first version | Guideline 2.3.3 wants the app in use, and a lock screen shows none of it. The reviewer found this |
| The `.vectorcraft` file isn't kept | Keep it beside the SVG | It holds a dated copy of everything, so it is different every time. VectorCraft opens the SVG just as well |
| The pages are made from `store/legal` by a script | Written by hand | The app, the repository and the web say the same, and a check notices when they don't |
| No typeface, script or picture from another server on the pages | A font service | "No trackers" stays true. GitHub still sees visitors' addresses, and the footer says so |

## 6. Verification

- [x] `node scripts/store/check.mjs --final`: 7 Turkish texts fit, 10 planted mistakes were found, nothing left to fill in
- [x] `node scripts/store/art/build.mjs`: 12 files in 2 sizes, 23 texts at 5.4 : 1 or better, 10 things clear of the seams, 81 numbers read back. Each run first tries planted mistakes and stops if one gets through
- [x] `node scripts/store/art/build.mjs --rebuild`: drawn twice from nothing, the same bytes as the files here
- [x] Picture 1 was made again after "Eldeki para": the capture of Özet comes from [run 53124822667](https://github.com/mertefesensoy/butcem-evde/actions/runs/53124822667). That run's captures for pictures 2 to 6 are the same as before, pixel for pixel
- [x] Picture 3 asks "Bu ay ne kaldı?" now, no longer "Bu ay elinde ne kaldı?". Its figure is income less spending, +30.940 TL. Since "Eldeki para" exists, "elinde" means what is left after investments too, and that would be 15.340 TL
- [x] The same words left the store description for the same reason
- [x] The owner approved all six pictures as the final set, and the publishing of both pages, on 1 January 2027, after seeing all of them in full size and a preview of each page
- [x] Both addresses answer without signing in, and what comes back is byte for byte `store/pages`: [Gizlilik](https://mertefesensoy.github.io/butcem-evde/gizlilik/), [Destek](https://mertefesensoy.github.io/butcem-evde/destek/). Opened in a fresh browser at 320, 390 and 1200 points, light and dark: nothing wider than the screen, no cookie, nothing fetched from another server
- [ ] Full CI on the last commit. Its run is named in the pull request, because a commit can't name its own run

**What the reviewer of the pictures said.** Somebody fresh, an AI agent that drew none of them, gave 12.5 of 20 to the first version and 16 of 20 to the second. Nearly everything found was repaired, and the version after that was not scored. Left as it is, each for a reason:

| Finding | Why it stays |
|---|---|
| Picture 1 says 284.500 TL are owned, picture 2 says 440.300 TL are saved | Both are the app's own numbers: the goal also counts 350.000 TL from before, which isn't part of net worth |
| The round window in picture 1 can be read as an "i" | It is the app's mark, the drop and the water under it |
| The small line in picture 3 repeats a line of the app | It says which figure is meant |
| The battery shows that it's charging | The captures aren't retouched |
| "2030 Mart'ta olur" in picture 2 | The app's own words, worked out from the sample |

## 7. Related Docs

- [Store pack](../../store/README.md)
- [TestFlight without a Mac](2027-01-01-testflight.md)
- [Design system](../../DESIGN.md)
