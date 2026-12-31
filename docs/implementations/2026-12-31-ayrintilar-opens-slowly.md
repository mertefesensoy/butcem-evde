# 2026-12-31 — Ayrıntılar sometimes needs up to a minute to open under XCTest

**Status:** In progress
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

## 2. What Changed

| File | Change |
|------|--------|
| `App/Goal/GoalScreen.swift` | Ayrıntılar is pushed through a path instead of a Boolean. |
| `AppTests/GoalTests.swift` | A test that reads `App/Goal` and fails if a page there is pushed in another way than through the path. |
| `UITests/GoalTests.swift` | Two tests: the page opens once and again; going back ends the moment. |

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

### What the variants showed

Run 52917817024, 701 openings on three Macs. Waits over 8 s: `a` 8, `s` 10, `t` 7, `e` 9, `l` 5, about 100 openings
each; `ay` and `varlik-hedefi` 0 of 100 each. So it isn't the slider, the clock, the page's type or the lake.

Run 52925996120, 432 openings, with the recorder on. "First commit" is how long the main thread was busy after 1.5 s
in the app's first Core Animation commit, from the app's own stacks:

| Name | What it opens | Wait over 8 s | First commit busy over 3 s |
|------|---------------|---------------|----------------------------|
| `a` | Ayrıntılar as it is | 2 of 62 | 8 of 62 |
| `g` | without the tap gesture | 3 of 63 | 5 of 63 |
| `d` | without swipe and long press | 3 of 61 | 7 of 62 |
| `r` | 20 plain rows instead of the page | 4 of 60 | 6 of 62 |
| `p` | Ayrıntılar as it is, pushed by a path | **0 of 64** | **0 of 64** |
| `ay` | a month, which is pushed by a path | 0 of 62 | 0 of 62 |
| `hedef` | the lake, nothing pushed | 0 of 60 | 0 of 60 |

"Wait" is XCTest's "Wait for … to idle". The "ready" times that the probe prints as well start only after it, so they
don't show the slowness. Three openings that a reader of the logs will find:

- Two launches of `p` took 68 and 63 s (Macs 3 and 2, the second start after the first boot). The time lies between
  "Terminate" and "Setting up automation session", and the app's process began only 64 and 55 s after the launch was
  asked for; the waits were then 3.5 and 2.9 s. That was the simulator, before any code of the app ran.
- The longest wait of `p` was 7.1 s (Mac 1, `probe-1798704298-p-14448`). Its main thread used about 3 s of CPU time in
  the first 12 s, spread thinly, and mostly waited. That isn't the loop.

### The cause

**`navigationDestination(isPresented:)`, set while the app starts.** Not the page: 20 plain rows are as slow.

- In a slow opening the main thread uses a whole core in user code, for 77 s in the longest, while the other threads
  rest and the fixed piece of work costs what it always does. So it is a loop in the app's process and not a slow Mac.
- Nearly every stack of it is inside one `_firstCommitBlock`, `CA::Transaction::commit`, layout, `_UIHostingView`,
  `GraphHost.flushTransactions`: the first commit lays out again and again and doesn't end.
- What asks for the next round is in the stacks too. After a render, `NavigationAuthority.flushRequestQueue` writes the
  stack's observed state, and that invalidates the rule that reads it (`EnsureSeeds`), in the same commit. The
  resulting `ObservationGraphMutation` runs all through the loop: 215 stacks in the four variants with `isPresented`,
  none in `p`, `ay` and `hedef`. The parts that make those requests, `UpdateViewDestinationModifier.RequestWriter` and
  its `PreferenceDebouncer`, appear only with `isPresented` as well. All of these names are SwiftUI's; none is ours.

What is inferred and not seen: that each round's request is what causes the next one. SwiftUI's source is closed, and
why the loop ends sooner or later, or why a simulator that has just started makes it longer, isn't known.

### Plan for the change

`GoalScreen` gets a path, like `MonthsScreen`: `NavigationStack(path:)` with `navigationDestination(for:)` on the same
view as before. `showsDetails` becomes `path`, a list that is empty or holds `.details`. The button and
`-sheet ayrintilar` assign the whole list, so two quick taps can't push the page twice. The drop settles when the list
becomes empty. The page, its title, its bar and its marker stay as they are.

### Plan for the comparison, written before it ran

One build holds the old and the new `GoalScreen`, word for word, and a launch argument picks one. Three Macs open
old, new, new, old and so on, with a simulator restart every four minutes, both with the recorder.

- **Counts:** XCTest's wait over 8 s. **Counts as well:** the first commit busy over 3 s. That limit was chosen after
  seeing run 52925996120, so its result there only suggested the cause; this run tests it.
- An opening of the new one with a long first commit means the change failed. One with an idle main thread, or with
  a slow fixed piece of work, is the Mac's.
- If the old one is never slow in this run, the run proves nothing.

## 4. Mathematical / Statistical Details

Fisher's exact test, one-sided. With *K* slow ones among all *N* openings and *n* openings of the new kind, the chance
that at most *k* of the slow ones fall on the new kind, if the kind makes no difference, is
Σ(i = 0..k) C(K, i) · C(N − K, n − i) / C(N, n). For run 52925996120, "first commit busy over 3 s": *N* = 313, *K* = 26,
*n* = 64, *k* = 0 gives 0.002. Slow openings come in groups, so the openings aren't independent and the true
chance is higher; that is why episodes are counted too.

## 5. Design Decisions

| Decision | Alternatives considered | Why this one |
|----------|------------------------|--------------|
| Push through a path | Set the Boolean later than the start | A delay only hides the loop, and nobody knows how long is enough. |
| | Leave the app and let the audit wait longer | The loop is in the app's process, and a longer limit lowers a gate. |
| Assign the whole list | Append to it | Two quick taps would push the page twice. |
| Guard by reading the source | Time the opening | Most openings with the fault are quick, so a timing test would pass with it and fail on a slow Mac without it. |

## 7. Related Docs

- `docs/process/CI.md`, sections "Audits" and "Pictures" (another session is editing it, so there is no link yet)
