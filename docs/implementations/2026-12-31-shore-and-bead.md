# 2026-12-31 — The shore and the bead, a question before deleting, copying, and a skeleton

**Status:** In progress
**Branch:** `agent/design-lift`

---

## 1. Problem / Motivation

The critique of 30 December gave twelve of sixteen screens 15 to 15.7 of 20; the gate is 16. Hedef and Özet's lake have a character of their own, the other pages are a stock iOS list. On 31 December Mert asked for a creative design round, and in the same message for "loading animations, confirmation modules before destructive actions, copy to clipborad buttons, … add a loading skeleton".

## 2. What Changed

| Files | What |
|-------|------|
| `scripts/art/`, `Shared/Symbols.xcassets`, `Shared/Design/Drawing.swift` | 35 symbols and 9 scenes drawn as code, run through VectorCraft, checked for size; the largest has 4.2 KB |
| `Shared/Design/OwnSymbol.swift`, `App/States/SceneImage.swift` | The two-layer symbol, a row with one, and the page with a scene, in place of `ContentUnavailableView` |
| `Shared/Water/Lake.swift`, `ClearOfTheWaterline.swift` | The far bank and two depths; the layout that keeps the surface out of a text, now for the widget too |
| `Shared/Widgets/`, `Widgets/` | Net worth as a lake that reaches the widget's edges; words where iOS draws in one colour |
| `App/Summary`, `App/Months`, `App/Investing`, `App/Debts`, `App/Settings`, `App/Lock`, `App/States` | Symbols in the rows, scenes on empty, problem and lock pages, the sample's notice in one line |
| `App/Navigation/TabParts.swift` and the forms | `DeleteQuestion` before everything that deletes or replaces; the undo bar stays |
| `App/States/Clipboard.swift` | Copying on this iPhone only, for ten minutes; the button and its feedback |
| `App/States/LoadingScreen.swift`, `Skeleton.swift` | A plain page, and from 200 ms on the skeleton |
| `App/Forms/` | Arrows and "Bitti" above the keyboard, menus in line with the text, the value beside a price's date, an unknown category can be added from the search |
| `App/Goal/` | The shore on the goal's lake, during the moment too; named questions, copying, symbols, and the drawing of a full lake on Ayrıntılar |
| `App/Settings/`, `App/Reminders/` | The settings have their own bar with "Geri al"; they say when iOS blocks the reminders although the switch is on |
| `App/Restore/` | All fields that differ are counted, the file's name without its ending |
| `scripts/design/tokens.mjs`, `Shared/Colors.xcassets` | Stronger colours with Increase Contrast |

## 3. Implementation Approach

**The plan, in the order it is pushed.**

1. **Questions, copying, their pictures and tests.** `DeleteQuestion` names what goes; the swipe, the long press and the button in a form all ask it with iOS's confirmation dialog, and the undo bar stays. Restoring asks when it replaces something, and so does saving an asset when several purchases become one. `Clipboard.copy` puts a text on this iPhone's clipboard for ten minutes. New states for the pictures: the question, an empty tab, the skeleton.
2. **Symbols.** `scripts/art/symbols.mjs` holds the drawings, `scripts/art/build.mjs` runs them through VectorCraft and writes `Shared/Symbols.xcassets` in two layers, line and bead, so that the bead can take the colour of its kind. They grow with the text.
3. **Scenes and the lake.** The empty and problem pages, the cover, and the far bank and depth of Özet's lake. The richer lake is switched on by the caller. `App/Goal` came last, after the repair of Ayrıntılar was merged: the shore on the goal's lake, names in its questions, symbols in its rows, and the full lake.
4. **Pictures on all three phones, an independent review, corrections.**

**The skeleton** follows `AppModel.isLoading` (branch `agent/loading`). The page is plain at first, so that a quick start shows nothing that flashes; the skeleton comes after 200 ms and goes the moment the records are there. Nothing waits for it. With Reduce Motion it stands still.

## 4. Mathematical / Statistical Details

**The shore.** With height *H* and level *p* the surface is at *y = H (1 − p)*, as before. The bank rises from it by *min(y / 3, max(24, min(64, y / 5)))* points: at most 24 on a low card and 64 on Hedef, and always in the lowest third of the sky, and it is gone when there is no sky. The two depths begin at 42% and 78% of the way from the surface to the bottom and swing by 16% and 18% of it. All follow from *y*; none has an influence on it.

**A text clear of the surface.** For texts of heights *a* and *b*, with *e* to the edge, *g* between them and *c* to the surface, three cards are possible: one text on each side, *max((a + c + e) / (1 − p), (b + c + e) / p)*; both under water, *(a + g + b + c + e) / p*; both in the sky, the same over *1 − p*. The lowest is taken. In the small widget (141, 158 or 170 points) with *a* = 16, *b* = 54, *e* = 16, *g* = 8, *c* = 4 and the sample's *p* = 0.754, the second needs 130 points, so the debt fits on every iPhone. Where none fits, the debt is left out.

## 5. Design Decisions

[Three directions as pictures](../design/directions/README.md) come first; direction A is built.

| Decision | Alternatives considered | Why this one |
|----------|------------------------|--------------|
| Symbols of our own in rows, SF Symbols in bars, menus and buttons | Our own everywhere | iOS's bars and menus have shapes people already know; Apple's guidelines ask for them there. A category has no such shape. |
| Two layers per symbol | One flat template; a finished picture per colour | The bead carries the colour the dot in front of "Gelir" carries today, in light, dark and high contrast. |
| Scenes lie on dry land, the lake far away and flat | Water in the foreground | The height of water is a number in this app. A drawing must not say one. |

## 6. Verification

- `node scripts/art/build.mjs` compares the drawings with the catalog, and `--rebuild` draws all 44 again with VectorCraft and gets the same bytes; `node scripts/design/check-contrast.mjs` checks every pair of colours, with Increase Contrast too.
- `AppTests`: `DrawingTests`, `LakeCardTests`, `WidgetEntryTests`, and the tests of the questions, the clipboard and the skeleton. `UITests`: deleting, copying, the arrows in a form, a long reading that shows the skeleton.
- **What the pictures and the audit of run 52926076486 found, and what was done:** the surface ran through the debt in the small widget; the copy symbol ran off its card at the largest text; the amount in Yeni kayıt had a limit and no longer grew enough; a chip with a symbol was a text for VoiceOver, not a button; the bank stood behind "Kalan borç". All of these came with this change, and all are repaired.
- Nothing has run on a real iPhone.

- **What run 52946926683 and the open findings of 30 December led to:** the symbol of a category lies over its button, because inside it iOS 27 made two elements; a menu has one layout at every text size; at the largest text the digits stop at 75 points, so that two categories stand above the keypad on iPhone 17e and one on the SE (calculated from the pictures; `testTwoCategoriesStandAboveTheKeypadAtTheLargestText` measures it on the 17e); "Kapat" on the lake has a ring there; Hedef's bar buttons are white, because glass took the lake's turquoise and in dark mode differed from the page by only 1.2 to 1; in the net worth widget a long figure takes a smaller name with it.

- **What run 52962035795 found in the forms:** "Potentially inaccessible text" on each page at the normal text size where a menu row such as "Tür" could be seen, and on no other page of a form. The row had hidden its name from VoiceOver, as the rows of text fields do. But a field's element covers its whole row (36 to 354 points), and a menu's only the choice. The name is an element again, as in the row of a date, so VoiceOver reads the name and then the menu. The log's list of texts couldn't show this: it also has texts that are hidden from VoiceOver, such as "= 120". The menus' arrows also ended some 9 points right of the other values at that size (367 against 358 in the picture), because the row took away an inset that iOS adds only in front.

### The interface review, 31 December
A review against Apple's guidelines found nothing critical and two serious things. Nothing here could be compiled on this PC; the next run on GitHub does that, and its iOS 26 pictures have to show the first two.

| Found | Repaired by |
|---|---|
| "Hedef" was black on dark glass on iOS 26 (2.6:1) | `AppTab.labelTint(onDarkGlass:)`: white when the whole bar stands over water, only on iOS 26. `GoalScreen` says whether it does; in large text the lake scrolls, the glass is light there, and white would have 3:1 |
| No bar above the keyboard on iOS 26 | `KeyboardBar`, the app's own, in the lower inset. It doesn't depend on what iOS draws |
| An empty number field didn't say its hint | The hint is its value until something is typed |
| The number pad of Yeni kayıt couldn't be closed | A tap beside the chips closes it, and a category once the amount is written. With no amount yet the pad stays, because the amount comes next. In large text the categories are full rows with nothing beside them, so only the category closes it |
| "Tablo olarak kaydet" looked switched on while it was off | `ButtonLabel`, and a footer that says why |
| Three sentences appeared in silence | `Announcement.first`: the lock, the passcode, the reminders |
| Smaller things | A found record is teal and the number found is announced; no widget text under 11 points; a prompt of our own for the category search; errors that say what to do; an own element for the copy button on Özet; second lines in their column |

Left for the owner: a sheet over a sheet, and closing a changed form by a swipe, which would need a bridge into UIKit.

### The critique and audit, 31 December
A second review scored every screen; these are its small repairs, and nothing else was changed, because the scores belong to this design.

| Found | Repaired by |
|---|---|
| The privacy text didn't name every way out | The table, "Dosyayı paylaş" and "Kopyala" are in it, read from every place in the code that hands something over. Links and notifications carry no records |
| "Yeniden dene" was silent when it failed again | A line under the button and an announcement |
| A second "Kaydet" with the same mistake didn't scroll | `FormFocus` counts the refusals; the page follows the count, not the problem |
| "100b", small key dots, half an empty screen in large text | "100 bin", written by the chart: `compact` in MoneyCore stays as it is. The dots scale, and no room is kept in large text |
| Words nobody explained | One sentence each for the savings rate, what can be searched, the average cost and dividend, and the kind "Yatırım" |
| "Son fiyat" was the oldest one | "En eski fiyat" |
| A failed unlock named no next step | One sentence on the lock and one in Ayarlar. In large text the sentence takes the house's place, or it would lie over it |
| A hole under empty number rows in large text | No line is kept there |
| "Yeni kategori" looked like a grey word | A plus, and the prompt in the colour of a button |

The savings rate is (income − spending) ÷ income, as in MoneyCore, so an investment lowers nothing; the sentence says the same.

### What run 52997585959 showed, 31 December
Everything compiled, and 196 core, 164 app and 40 of 41 interface tests passed. The iOS 26.5 pictures of the SE show both serious repairs: "Hedef" has 6.3:1 in light mode, and the bar stands above the keyboard. Two things were red:

| Red | What it was | Now |
|---|---|---|
| The audit: "Kategori ara" may be clipped | True enough: at the largest text it ends at the very edge of the field on the SE | "Ara", on a page that is called "Kategori" |
| `testThePadOfANewRecordCloses`: a tap 16 points beside "Tüm kategoriler" opened that page | So close to a chip the tap still counts as the chip. Beside the last row there are only about 36 points, so the place to tap is really the end of the first row | The test taps there. Choosing a category is the main way to close the pad, and dragging the page works as before |

[Run 53007219311](https://github.com/mertefesensoy/sip/actions/runs/53007219311) has both repairs and is green: 196 core, 164 app and 41 of 41 interface tests, the audits of the changed pages, and the pictures of all three iPhones. "Ara" has room at the largest text, and the keyboard bar stands on each of them.

"100 bin" takes more room beside the chart than "100b": at the largest text the bars have about half of the card's width. The words were judged more important than wide bars there.

## 7. Related Docs

- [The brief for the design rules](../design/README.md), [DESIGN.md](../../DESIGN.md)
- [Reviews of 30 December](../reviews/2026-12-30-reviews.md)
- [ADR-0023](../architecture/adr/0023-delete-without-asking.md)
