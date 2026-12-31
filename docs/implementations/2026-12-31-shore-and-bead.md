# 2026-12-31 — The shore and the bead, a question before deleting, copying, and a skeleton

**Status:** In progress
**Branch:** `agent/design-lift`

---

## 1. Problem / Motivation

The critique of 30 December gave twelve of sixteen screens 15 to 15.7 of 20; the gate is 16. Hedef and Özet's lake have a character of their own, the other pages are a stock iOS list. On 31 December Mert asked for a creative design round, and in the same message for "loading animations, confirmation modules before destructive actions, copy to clipborad buttons, … add a loading skeleton".

## 2. What Changed

Filled in at the end.

## 3. Implementation Approach

**The plan, in the order it is pushed.**

1. **Questions, copying, their pictures and tests.** `DeleteQuestion` names what goes; the swipe, the long press and the button in a form all ask it with iOS's confirmation dialog, and the undo bar stays. Restoring asks when it replaces something, and so does saving an asset when several purchases become one. `Clipboard.copy` puts a text on this iPhone's clipboard for ten minutes. New states for the pictures: the question, an empty tab, the skeleton.
2. **Symbols.** `scripts/art/symbols.mjs` holds the drawings, `scripts/art/build.mjs` runs them through VectorCraft and writes `Shared/Symbols.xcassets` in two layers, line and bead, so that the bead can take the colour of its kind. They grow with the text.
3. **Scenes and the lake.** The empty and problem pages, the cover, and the far bank and depth of Özet's lake. `App/Goal` isn't touched: the richer lake is switched on by the caller.
4. **Pictures on all three phones, an independent review, corrections.**

**The skeleton** needs `AppModel.isLoading`, which the lead session was asked for. Until it is there, only reading a backup can show one.

## 4. Mathematical / Statistical Details

Filled in at the end: the lake's far bank and depth lines are drawn from the surface, never the other way round.

## 5. Design Decisions

[Three directions as pictures](../design/directions/README.md) come first; direction A is built.

| Decision | Alternatives considered | Why this one |
|----------|------------------------|--------------|
| Symbols of our own in rows, SF Symbols in bars, menus and buttons | Our own everywhere | iOS's bars and menus have shapes people already know; Apple's guidelines ask for them there. A category has no such shape. |
| Two layers per symbol | One flat template; a finished picture per colour | The bead carries the colour the dot in front of "Gelir" carries today, in light, dark and high contrast. |
| Scenes lie on dry land, the lake far away and flat | Water in the foreground | The height of water is a number in this app. A drawing must not say one. |

## 6. Verification

Filled in at the end.

## 7. Related Docs

- [The brief for the design rules](../design/README.md), [DESIGN.md](../../DESIGN.md)
- [Reviews of 30 December](../reviews/2026-12-30-reviews.md)
- [ADR-0023](../architecture/adr/0023-delete-without-asking.md)
