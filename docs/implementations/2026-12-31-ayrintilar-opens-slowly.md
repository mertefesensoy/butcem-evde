# 2026-12-31 — Ayrıntılar sometimes needs up to a minute to open under XCTest

**Status:** Plan
**Branch:** `agent/ayrintilar-hang`

---

## 1. Problem / Motivation

While the page Ayrıntılar (Hedef tab) opens in the audit at the largest text, the app is sometimes busy for 10 to
61 seconds. That stops the audit and keeps `night` red. Nobody knows which code is responsible.

What the recordings of run 52907512372 and the older logs say (read before any code was changed):

- **It comes in episodes, and the Mac takes part.** 12 of 266 openings took more than 8 s; 11 of them lie between
  06:02:53 and 06:08:30 UTC, on three separate Macs. In the same minutes launches took up to 43 s, other steps of the
  audit stood still for up to 21 s, and `sample`, a process of its own, began up to 44 s late.
- **But this page is hit and others aren't.** Where screens alternated, Ayrıntılar was slow 7 times in 93 openings
  and its neighbours never in 94. In one episode `varlik-hedefi` opened in 3.1 to 3.8 s right between openings of
  Ayrıntılar of 34.6 and 32.4 s.
- **`sample` can't answer it.** It takes few pictures when it matters, has no times in it, and the app waits for it
  whenever it loads a library. Most of its recordings of slow openings began after the wait was over.

So the question is what on this page turns a mildly slow Mac into a very slow opening.

## 3. Implementation Approach

**Plan, before any change to the app.** A throwaway build (branch `probe/ayrintilar-fix`, never merged) records itself
from its first moment, every 100 ms: the CPU time of every thread, user and system apart; the stacks of the main thread
and of every busy thread, with the time; and how much CPU time a fixed piece of work costs, which shows a Mac whose
CPU itself is slow. One test opens these in turn, in the same minutes on the same Mac:

| Name | What it opens | What it separates |
|------|---------------|-------------------|
| `a` | Ayrıntılar as it is | the fault |
| `s` | without the section with the slider | the slider and its texts |
| `t` | further goals without `TimelineView` | the clock in a list row |
| `e` | every section as `AnyView` | the depth of the page's type, which SwiftUI analyses on a background thread |
| `l` | without the lake underneath | the push over the lake |
| `ay`, `varlik-hedefi` | a pushed list and a form | other screens in the same minutes |

The app is changed only when a variant stays quick while `a` is slow, or a stack names the code. Old and new are
then compared alternately in the same way, and episodes are counted as well as openings.

## 7. Related Docs

- `docs/process/CI.md`, sections "Audits" and "Pictures" (another session is editing it, so there is no link yet)
