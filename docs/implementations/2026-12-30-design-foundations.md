---
id: IMPL-2026-12-30-design-foundations
title: Colours, the contrast check, shared parts and the screen briefs
status: in-progress
date: 2026-12-30
owner: Mert Efe Şensoy
related: [DESIGN-RULES, SRS, ADR-0020, ADR-0021, ADR-0022, ADR-0023, IMPL-2026-12-30-night-plan]
---

# 2026-12-30: Colours, the contrast check, shared parts and the screen briefs

**Status:** In progress. The scripts run and are checked; the Swift hasn't been compiled, and no screen has been built from the briefs yet.
**Branch:** `agent/design`

---

## 1. Problem / Motivation

Several people build the screens at the same time. Without one source for colours, words and layout rules they would differ, and nobody would know whether a text can be read ([NFR-A11Y-001](../srs/SRS.md#nfr-a11y-001), [NFR-A11Y-003](../srs/SRS.md#nfr-a11y-003), [NFR-A11Y-005](../srs/SRS.md#nfr-a11y-005), [NFR-UX-001](../srs/SRS.md#nfr-ux-001)).

## 2. What Changed

| File | Change |
|------|--------|
| `scripts/design/tokens.mjs` | Holds the colours; writes and checks the colour sets and `Colors.swift`; compares with `DESIGN.md` and the demo |
| `scripts/design/check-contrast.mjs` | Measures every allowed pair; refuses unchecked colours in Swift; runs in CI |
| `scripts/design/texts.mjs` | Checks the text tables in the briefs and prints them as JSON for `Strings/` |
| `Shared/Colors.xcassets/` | Generated: eleven colours, light and dark. The accent colour keeps its values and is generated now too |
| `Shared/Design/Colors.swift` | Generated: `Palette` |
| `Shared/Design/Style.swift` | `Space`, the figure fonts, `quiet()`, `spoken`, `AmountRow`, `GaugeRow`, `FigureHeader`, `CompareBar`, `MissingNote`, `FilledButton` |
| `docs/design/` | The shared rules, the shared words and nine briefs |
| `docs/architecture/adr/0020` to `0023` | Four proposed decisions |

## 3. Implementation Approach

**Colours have one source.** `tokens.mjs` keeps each token once. With `--write` it writes the files; without it, it compares them and reports a difference. `check-contrast.mjs` calls the same comparison, so CI notices a file edited by hand.

**Contrast is checked by a list of allowed pairs,** not by reading screens. A pair that isn't listed isn't allowed. The script also reads the app's Swift files and refuses what the list can't vouch for: `.secondary`, `.tertiary` and colours written as numbers. A line may opt out with `// contrast: <reason>`. The brand's generated file has its own colours; each must equal the token of its name.

**Shared parts are few.** Each is used by at least two screens, brings no texts of its own, and turns from a row into a column at accessibility text sizes. `GaugeRow` takes any gauge, so it doesn't depend on the bowl's file.

**A brief says** what the person wants, the order on screen with real sample numbers, system components, both languages, the largest text, VoiceOver, empty and problem states, and what isn't there. The numbers were worked out from the sample ledger; the names and rules follow the core's code as it was at `899eae4`: number and date formats, the restore plan, storage problems and the widget snapshot.

## 4. Mathematical / Statistical Details

**Relative luminance** (WCAG 2): *L = 0.2126 R + 0.7152 G + 0.0722 B*. Each channel *c* from 0 to 255 is first made linear: with *s = c/255*, *s/12.92* up to 0.03928, otherwise *((s + 0.055)/1.055)^2.4*.

**Contrast ratio:** *(lighter + 0.05) / (darker + 0.05)*. Floors: 4.5 for every text, large text included, and 3 for marks that carry meaning.

**A translucent colour** with opacity *a* is laid over its background first: *a · front + (1 − a) · back* for each channel, rounded.

## 5. Design Decisions

| Decision | Alternatives considered | Why this one |
|----------|------------------------|--------------|
| Own secondary text colour, and a colour for text on göl ([ADR-0020](../architecture/adr/0020-two-more-colour-tokens.md)) | iOS's own | 3.44:1 and 1.98:1 fail the requirement |
| The drop plays for "Para ekle" only ([ADR-0021](../architecture/adr/0021-what-plays-the-drop.md)) | Also for Yatırım records | Nothing would rise |
| Texts stay and change colour at the waterline ([ADR-0022](../architecture/adr/0022-text-on-the-lake.md)) | Moving texts, a panel, a list at large sizes | Readable at every level and size |
| Deleting doesn't ask ([ADR-0023](../architecture/adr/0023-delete-without-asking.md)) | Ask and undo | One protection is enough |
| Bars that compare amounts have no track | `ProgressView`, as in the demo | A track says "of a limit", and orange on its grey is 2.73:1 |

### Where the demo's figures and actions went

| Demo | Here |
|---|---|
| Özet: net worth, kinds, this month, chart, years, start buttons, sample | [Özet](../design/screens/ozet.md), same order |
| Aylar: opens on this month, arrows to the months beside it | [Aylar](../design/screens/aylar.md): a list of months, each with its result; a month is one tap |
| Yatırım: portfolio, return, target, assets, crypto, cash | [Yatırım](../design/screens/yatirim.md). The bar in every row is gone, its percentage stays |
| Borç: total, card, plan, others, finished | [Borç](../design/screens/borc.md). "5 taksit kaldı" is inside the row, "4 / 9 ödendi" outside |
| Hedef: percentage, contribution, account, left, slider, assets, "+" | [Hedef](../design/screens/hedef.md): percentage, saved and left on the lake, the rest and "Varlık ekle" under Ayrıntılar. The two-coloured bar is gone, both amounts stay |
| Ayarlar: backup, restore, privacy, delete everything | [Settings](../design/screens/settings-restore-lock.md) |
| Forms: record, asset, purchase, prices, debt, goal, target per asset | [Forms](../design/screens/forms.md) |
| "Bu kayıt silinsin mi?" | Gone; [undo](../design/screens/states.md#undo) instead |

## 6. Verification

- [x] `node scripts/design/check-contrast.mjs`: 110 pairs pass, 5 known bad ones fail.
- [x] `node scripts/design/texts.mjs`: no Turkish key with two English texts, no placeholder that differs. CI doesn't run it yet.
- [x] All the briefs' texts together, plurals included, pass `scripts/strings/build.mjs` in a copy outside the repository.
- [x] Every text quoted in a brief was compared with the tables; what is left over are names, dates and numbers.
- [x] **Mutation check.** Each change below was made by hand, the script had to exit 1, and the change was taken back:

  | Change | What the script said |
  |---|---|
  | `ikincil` lighter, `#8A8A8E` | 3.08:1 on the page, 3.44:1 on a cell |
  | `golUstu` white in dark | 1.98:1 |
  | `gelir` lighter | Differs from `DESIGN.md` and from the demo |
  | The floor for text lowered to 1 | "The check is broken": the known bad pairs passed |
  | A colour set edited by hand | Out of date |
  | A Swift file with `.secondary` | Named the file and line. A comment, `secondarySystemGroupedBackground` and a line with a reason weren't reported |
  | `su` in the brand's file changed from `1C` to `2C` | Named the file and line. The real file passes |
  | The floor for `su` raised to 4.5 | 3.89:1 |

- [x] The Swift compiles without warnings on GitHub's macOS machine ([run 52715070603](https://github.com/mertefesensoy/sip/actions/runs/52715070603)).
- [ ] Pictures of each screen in light, dark and at the largest text size agree with the briefs. Look at "Kaydet" in the dark forms and at the status bar on Hedef in dark.
- [ ] On a locked iPhone, widgets hide what the [brief](../design/screens/widgets.md#amounts) says, with access while locked both on and off.
- [ ] VoiceOver reads "-12.300 TL" as minus and "USD" in a way people understand. Needs an iPhone.

**Not covered by the check:** colours that iOS chooses by itself (bars, alerts, disabled controls, tinted widgets), a section header where the token was forgotten, and whether a screen really puts a colour on the background it was approved for.

## 7. Related Docs

- [The rules every screen shares](../design/README.md)
- [Words that appear on more than one screen](../design/texts.md)
- [DESIGN.md](../../DESIGN.md)
- [Requirements](../srs/SRS.md)

## Backlinks
<!-- backlinks:start -->
- [Documentation map](../README.md)
- [Requirements traceability (generated)](../testing/TRACEABILITY.md)
<!-- backlinks:end -->
