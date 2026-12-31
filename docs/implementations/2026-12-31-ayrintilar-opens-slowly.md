# 2026-12-31 — Ayrıntılar sometimes needs up to a minute to open under XCTest

**Status:** Done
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

### Result

Run 52937957408, 411 openings on three Macs, commit `245ebc4` of the throwaway branch:

| | Old, by a Boolean | New, by a path |
|---|---|---|
| Wait over 8 s | 20 of 206 | 2 of 205 |
| Wait, median and longest | 3.7 s, 33.7 s | 2.5 s, 9.7 s |
| First commit busy over 3 s after 1.5 s | 36 of 207 | 0 of 205 |
| The same, longest | 30.6 s | 3.0 s |
| Stacks with an observation change in the first commit | 244 | 1 |

By the rules above, the change passes. The loop came in all three Macs with the old one and in none with the new one.

- **Episodes.** Slow openings at most five minutes apart are one episode. There were eight, on three Macs. The old one
  was slow in all eight; the new one in two of them, once each.
- **The two slow openings of the new one are the Mac's.** `probe-1798709160-new-10142` (Mac 3, 9.3 s) and
  `probe-1798709259-new-15725` (Mac 2, 9.7 s): after the first second the main thread is almost idle, and there is no loop.
- **The new one's 3.0 s** (`probe-1798709543-new-18974`) lies just under the limit, but it isn't the loop: the main thread
  mostly waited, and an observation change doesn't keep coming back.
- **A stricter count gives the same picture.** Counting only the CPU time of the main thread in the first commit after
  1.5 s, the old one is over 3 s in 37 of 207 and the longest new one is 0.9 s. This count was made after the run.
- **Another count differs, and it was the wrong one.** The lead session's own tool found 15 of 207 for the old one. It
  looks for the first commit by its name, and names are written at the end of a recording: 47 recordings of the old one and
  84 of the new one have none, nearly all cut off before their end. A count without names, all CPU time of the main thread
  after 1.5 s, has the old one over 3 s in 57 of 207 and the new one in 0 of 205.
- **What the change doesn't touch.** Before the wait, a launch can take over 15 s, mostly before the app's process
  exists: 6 times with the new one and once with the old one. The order old, new, new, old usually puts a new one right
  after a slow old one. Where the process did exist early, its main thread was mostly idle.

## 4. Mathematical / Statistical Details

Fisher's exact test, one-sided. With *K* slow ones among all *N* openings and *n* openings of the new kind, the chance
that at most *k* of the slow ones fall on the new kind, if the kind makes no difference, is
Σ(i = 0..k) C(K, i) · C(N − K, n − i) / C(N, n). For run 52925996120, "first commit busy over 3 s": *N* = 313, *K* = 26,
*n* = 64, *k* = 0 gives 0.002. That limit was chosen from the same data, so it is only a hint. For run 52937957408,
"wait over 8 s": *N* = 411, *K* = 22, *n* = 205, *k* = 2 gives 0.00004; "first commit busy over 3 s": *N* = 412, *K* = 36,
*n* = 205, *k* = 0 gives 3 · 10⁻¹². Slow openings come in groups, so the openings aren't independent and the true
chance is higher; that is why episodes are counted too.

## 5. Design Decisions

| Decision | Alternatives considered | Why this one |
|----------|------------------------|--------------|
| Push through a path | Set the Boolean later than the start | A delay only hides the loop, and nobody knows how long is enough. |
| | Leave the app and let the audit wait longer | The loop is in the app's process, and a longer limit lowers a gate. |
| Assign the whole list | Append to it | Two quick taps would push the page twice. |
| Guard by reading the source | Time the opening | Most openings with the fault are quick, so a timing test would pass with it and fail on a slow Mac without it. |

## 6. Verification

- [x] Old against new, in turn: run 52937957408, above.
- [x] The app's tests and the new ones, commit `3a70bf5`: run 52937911694, job "App (iOS)". `hedefPushesItsPagesThroughAPath`,
      `testTheDetailsOpenOnceAndAgain` and `testGoingBackEndsTheMoment` passed.
- [x] The audits at the largest text: both jobs of the same run.
- [x] The new tests notice a broken app: job "Do the new tests notice" of run 52937957408. It ran the three on Xcode 27:

| The app | Guard test | Opens once and again | Going back ends the moment |
|---|---|---|---|
| as it is | passed | passed | passed |
| with the old `GoalScreen` | **failed** | passed | passed |
| without `settle` when the path is empty | passed | passed | **failed** |
| appending to the path instead of assigning it | passed | **failed** | passed |

The commit of the throwaway branch, `245ebc4`, is gone with the branch; the recordings stay with the runs for seven days.

**What stays unknown**

- Why SwiftUI's loop ends sooner or later, and why it is longer on a simulator that has just started.
- Whether a person ever met it. Everything here was measured in a simulator with iOS 26.5, under XCTest, at the largest
  text, with the page pushed while the app starts. A tap on "Ayrıntılar" wasn't timed, and nothing ran on an iPhone.
- `App/Forms/TransactionForm.swift` pushes its category list with a Boolean too, after a tap. Nobody has seen it slow.
  Branch `agent/undo-money` (a59a11c) changes it and lets the guard test read all of `App/`; it isn't on `night` yet.

## 7. Related Docs

- `docs/process/CI.md`, sections "Audits" and "Pictures" (another session is editing it, so there is no link yet)
