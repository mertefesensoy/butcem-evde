---
id: IMPL-CI-PICTURES
title: Launch options, pictures, audits and the no-network check
status: draft
date: 2026-12-30
owner: Mert Efe Şensoy
related: [CI, ADR-0040, ADR-0041, ARCHITECTURE, TEST-STRATEGY]
---

# 2026-12-30 — Launch options, pictures, audits and the no-network check

**Status:** Works. The last full run ([53030831375](https://github.com/mertefesensoy/sip/actions/runs/53030831375)) is green.
**Branch:** `agent/ci`

---

## 1. Problem / Motivation

Nobody here can run the app. Screens are judged from pictures that CI takes, so the pictures have to show the right screen, finished, or fail. [NFR-CI-001](../srs/SRS.md#nfr-ci-001), [NFR-A11Y-002](../srs/SRS.md#nfr-a11y-002), [NFR-A11Y-003](../srs/SRS.md#nfr-a11y-003), [FR-SEC-003](../srs/SRS.md#fr-sec-003).

## 2. What Changed

| File | Change |
|------|--------|
| `App/Debug/LaunchOptions.swift` | The tab and sheet names, and the launch arguments, read only in DEBUG builds. |
| `App/Debug/ScreenReady.swift` | `.ready(…)`, by which a screen says that it is up, and `.stillWhenAsked()`. |
| `AppTests/LaunchOptionsTests.swift` | Arguments are read, unknown names are errors, no two screens share a name. |
| `App/Forms/FormRows.swift` | The name beside a date is no longer hidden from VoiceOver. |
| `UITests/` | Opens any built screen, audits each page of it at two text sizes, tries the tab bar, and lists accepted findings in one file. |
| `scripts/ci/screens.mjs` | Finds the built screens in the code. |
| `scripts/ci/screens.sh` | Takes the pictures, among them the signature moment and the widgets. |
| `scripts/ci/home-screen.sh` | Puts the app on the first page of the Home Screen and takes its picture. |
| `scripts/ci/home-icon.py` | Says whether our icon is the first one in that picture, with its own name under it. |
| `scripts/ci/simulator.sh` | Finds a simulator by name, or makes it (the iPhone SE). |
| `scripts/ci/audit.sh` | Audits a list of screens, names a screen on which the simulator hung, restarts the simulator and goes on with the rest. |
| `scripts/ci/settle.sh` | Waits after a simulator's boot until the Mac is quiet. |
| `scripts/ci/watch-stalls.sh` | Records what the app and the Mac are doing while a test waits for the app. |
| `scripts/ci/pages.sh` | Page-by-page sheets from the audits' results. |
| `scripts/ci/wait-for-app.sh` | Waits until this run's build has been uploaded. |
| `scripts/ci/contact-sheets.py` | One sheet per screen, an overview, and page-by-page sheets from the audits. |
| `scripts/ci/check-no-network.mjs` | Reads the source for anything that could reach the network. |
| `scripts/ci/check-release.sh` | Reads the finished release build for test code, networking and foreign libraries. |
| `.github/workflows/ci.yml` | Runs the checks above, the core's tests on a Mac, and the pictures in their own jobs on `macos-26` ([ADR-0041](../architecture/adr/0041-pictures-on-ios-26.md)). |

## 3. Implementation Approach

- **A screen names itself.** `.ready(.newRecord)` writes `yeni-kayit` once the view has appeared. The script deletes the file before each start and waits for that exact name, so the tab behind a sheet can't pass for the sheet. [ADR-0040](../architecture/adr/0040-pictures-wait-for-the-app.md) has the reasons.
- **One list.** The names are the enum's raw values, and "built" means that some view calls `.ready` with that case. Pictures, audits and the tab bar test all start from it.
- **The audit scrolls.** Apple's audit sees only what is on the display, so the test runs it, swipes, waits until nothing moves, and runs it again until the texts stay where they are.
- **An exception has to prove itself.** The audit reports contrast without an element where text lies under iOS's glass bars. The test reads the frames on the display first and accepts that finding only when such a text exists. "This text doesn't grow" is measured at the largest text, and a button's contrast in the page's picture.
- **What belongs to a bar is read from the element tree, not from the place.** A text that has scrolled behind a bar lies inside the bar's frame just like the bar's own buttons. Going by the place alone, the test took "Açıklama" under the keypad for a key and measured the black digits: 21.0 to 1. So it also refuses to measure where a text of another element lies.
- **Allowed modules, not forbidden ones.** The network check knows what may be imported. A framework nobody thought of fails like a third-party one.

## 5. Design Decisions

| Decision | Alternatives considered | Why this one |
|----------|------------------------|--------------|
| `LaunchOptions` exists in every build and is empty in release | `#if DEBUG` around the type | Callers stay free of `#if`; the release check proves that the reading code is gone |
| An unknown screen name stops the app | Open Özet | A picture of the wrong screen would be worse than none |
| One workflow for tests and pictures | A `pictures.yml` that builds again | A second build needs a second `xcode-27` machine, and those are what we wait for |
| The audit is asked about text sizes only at the top of a screen; below, every text is measured | An exception for each finding without an element | The audit pushes those texts off the display itself, so it can't answer. Measuring found every text that both sizes had in the logs to be at least 1.6 times as high |
| The audits close the keyboard, in the app itself (`-nokeyboard 1`) | Accept what lies under the keyboard; close it with a swipe | Accepting hides half of every form from the audit. A swipe down can close the sheet as well, and a number keypad has no key that closes it |
| The Home Screen's own list of icons is edited | Swipe to the app's page | `simctl` can't swipe, and an interface test would need the iOS 27 machine |

## 6. Verification

Nothing here needs a physical device.

- [x] `node scripts/ci/check-no-network.mjs` passes. It is its own mutation check: every run plants 17 violations (a networking import, `URLSession`, a web address, a remote package, an iCloud entitlement and others) and fails if one gets through, or if one of 4 harmless samples is reported.
- [x] The blank screens that had passed as Hedef and Yatırım in run 52676557559 are called blank by the colour count, and the other eight tested pictures aren't.
- [x] `screens.sh` against a fake `simctl`: it takes every picture. When the app stops on one screen, it takes the others and fails. When the moment stands still, it fails.
- [x] `home-screen.sh` against a fake `simctl`: it works when nothing hangs; when the Home Screen hangs once, it boots the simulator again and goes on; it fails when that never helps, and when our icon isn't the first one.
- [x] `home-icon.py` on seven real pictures: yes for the four with today's icon, no for the black display and the two with the old icon. On changed ones: no for another app in the first place, and no when the name under the icon is the same with and without the app.
- [ ] `home-screen.sh` with the second boot, and `home-icon.py`, on a Mac.
- [x] The audits that ask about text sizes only at the top, with the keyboard closed, on a Mac ([run 52707617621](https://github.com/mertefesensoy/sip/actions/runs/52707617621), normal text): 25 screens on 40 pages. In the pages every list moves forwards only and comes to its end. Three findings were left (below).
- [x] The same at the largest text for 12 screens, each to its end, with the check that the list stays in place ([run 52730900202](https://github.com/mertefesensoy/sip/actions/runs/52730900202), attempt 4). Three findings, all named in `AuditExceptions.swift` or measured by the test since.
- [x] Eight more screens at the largest text, each to its end ([run 52771219805](https://github.com/mertefesensoy/sip/actions/runs/52771219805), attempt 3).
- [x] Özet at the largest text, to its end ([run 52880205005](https://github.com/mertefesensoy/sip/actions/runs/52880205005)). Before, only its first page was seen: a swipe that got lost counted as the end of the screen. Now it takes two.
- [x] Ayrıntılar, Yedek yükle, the locked phone and the app switcher's cover at the largest text (the same run; Ayrıntılar in the third try).
- [x] The exception for "Kalan borç" and "70.100 TL" on Özet, in two steps. First it compared the real frame with rounded numbers and never applied. Then it compared the rounded frame, and "70.100 TL" failed again: rounding outwards gives 59 or 60 points, depending on where the text stands ([run 52826399575](https://github.com/mertefesensoy/sip/actions/runs/52826399575)). Now it compares the real frame with the height of a line, 49 points × 1.193 = 58.5. Both texts are whole in the pictures of all three iPhones.
- [x] The same exception in a run (the same run).
- **Known, not excepted:** on iOS 27.2, at the largest text, the audit doubts the contrast of the title "Ayarlar" while a text is blurred behind it (the same run, page 7). In the picture it has 13.8 to 1 against the darkest spot beside it. `night` audits the largest text on iOS 26.5, where this has never come up. Since 31 December there is an exception for this one title all the same, because branches that name `ayarlar` failed for it (below).
- [ ] Three more exceptions and a changed one, from [run 52946926683](https://github.com/mertefesensoy/sip/actions/runs/52946926683) of the new design, in a run. Each was compared with the pictures first:

| Finding, at the largest text on iOS 27.2 | What the pictures show |
|---|---|
| "Net varlık" cut off, Özet | Whole on the iPhone 17e and the 17 Pro Max, one line high, 195 points wide |
| "Toplam getiri" cut off, Yatırım | Never in the open on the 17e: half under the tab bar, then half under the title. Whole on the 17 Pro Max, and as wide as the log says for the 17e |
| A text at the top of Yedek yükle cut off, without saying which | Everything there is whole on three iPhones, at the normal and the largest text. The sizes between them are in no recording since the file name lost its ".json"; only the counts, one or two digits, are held to one line |
| Contrast of the title "Ayarlar", page 7 | Black on the bar's glass, 11 to 1 against the darkest row of pixels beside its letters |

- [x] The pictures without iOS's English tip about sliding across the keyboard, which stood in the keyboard's place on Yeni varlık (the same run). It is gone in [run 53030831375](https://github.com/mertefesensoy/sip/actions/runs/53030831375). `screens.sh` tells iOS that the tip has been shown; [Chromium's scripts](https://github.com/chromium/chromium/blob/main/ios/build/bots/scripts/iossim_util.py) do the same.
- [x] `measureContrast`, which judges a page in the picture when the audit for contrast doesn't finish. It ran twice, on Borç and on one debt's page; the lowest contrast was 5.3 to 1 ([run 52771219805](https://github.com/mertefesensoy/sip/actions/runs/52771219805)).
- [x] `wait-for-app.sh` against two real runs: it returns at once when the app is there, and fails at once when the job was cancelled.
- [x] Real pictures on iOS 27.2 ([run 52682546320](https://github.com/mertefesensoy/sip/actions/runs/52682546320), six screens) and on iOS 26.5 ([run 52682658358](https://github.com/mertefesensoy/sip/actions/runs/52682658358), five stand-ins). I looked at the overviews and, for iOS 27.2, at the sheet of every real screen: right screen, right look.
- [x] The picture jobs of `ci.yml` on `macos-26`: large ([run 52685113299](https://github.com/mertefesensoy/sip/actions/runs/52685113299), 74 of 75 pictures; the last one failed on a blinking cursor, which `screens.sh` has since learned to ignore) small (the same run, and [run 52687650605](https://github.com/mertefesensoy/sip/actions/runs/52687650605)), and SE ([run 52695975182](https://github.com/mertefesensoy/sip/actions/runs/52695975182)).
- [x] The Home Screen, light and dark: "Bütçem Evde" is whole on the small iPhone (run 52687650605) and on the SE (run 52695975182).
- [x] Tests that Xcode 27 built run under Xcode 26 on iOS 26.5 (run 52687650605).
- [x] `audit.sh` against a fake `xcodebuild`: it goes on after a hang, fails for it, gives up after three tries, and names what nobody looked at.
- [x] `audit.sh` on a Mac, when nothing hangs (run 52707617621).
- [x] `audit.sh` against fakes, again with the time limit and the restart: it fails after a finding, after a hang and after a try that froze, and in the last two it restarts the simulator and looks at the rest.
- [x] `watch-stalls.sh` against fakes: it records a silent test, and a failed test step stays failed, a passed one passed.
- [x] `settle.sh`, `watch-stalls.sh` and the second swipe on a Mac ([run 52820131827](https://github.com/mertefesensoy/sip/actions/runs/52820131827) and [run 52826399575](https://github.com/mertefesensoy/sip/actions/runs/52826399575)): all 29 interface tests passed both times, no test was silent for 25 seconds, and Özet was audited to its end, 3 pages at the normal size and 9 at the largest. The Mac never got quiet: after ten minutes its load was still 98 and 349, so the waiting helps less than hoped.
- [x] `audit.sh` on a Mac, going on after a real hang (run 52839254408, attempts 3 and 4): it restarted the simulator, looked at the five screens that were left, and the job stayed red.
- [x] `audit.sh` against a fake `xcodebuild` with the real list of screens: both halves together name each of the 25 screens once, `borc-kaydi` comes last in its half, and the order at the normal text is unchanged.
- [x] The audits with every screen in one run, 32 of them at both text sizes, without a finding that isn't explained ([run 53030831375](https://github.com/mertefesensoy/sip/actions/runs/53030831375)). `borc-kaydi` finished its third page there and in the run before, which it never did with the old design.
- [ ] The dark and the tinted icon on the Home Screen. The dark picture has a dark wallpaper but light icons.
- [x] `check-release.sh` on a real release build ([run 52715070603](https://github.com/mertefesensoy/sip/actions/runs/52715070603)).

What the first audits of all 25 screens taught (run 52687650605): the test looked at the same page up to eight times, because a cursor or a scroll bar made two pictures differ, and it measured lists that were still springing back, about 22 points beside the text. Most contrast findings in the middle of a screen come from that. Real ones were the text fields: with a prompt of their own they had no name for VoiceOver.

The next audits (run 52695975182, normal text) left five findings on the last pages of Özet and Yatırım, four of them without an element. The recording of run 52687650605 shows why: the audit goes through all text sizes, the list jumps up at the first step, and the texts in question leave the display. At the largest text the last line of Özet is whole: 167 points high, which is three lines, and it needs three. On Yatırım nobody has measured whether a text gets cut off, and its amounts may shrink to half their size (`Shared/Design/Style.swift`).

At the largest text (run 52697890007, still with the question about clipped texts on every page) eight screens never came to their end within 20 pages: that question sent the list back after every swipe. For 16 of the 21 contrast findings below the first page, the frame doesn't match where the text stands in the picture. So this question is now asked at the top only, and the test compares the places of the texts before and after each audit: a screen whose list has moved by more than 2 points fails at once and says how far. On the first page the question stays at both text sizes, because the two audits don't replace each other: six findings at the largest text had no counterpart at the normal one. "Two swipes bring nothing new" would be the wrong sign for the end: Ayarlar showed the same texts on pages 5, 6 and 7, and more on page 8.

**"Potentially inaccessible text" without a name.** A text that is hidden from VoiceOver and that no other element covers sets it off. Run 52707617621 audited Kayıt and Borç kaydı twice with one build: with the name of the date row hidden, both had the finding; with the name shown, neither had. Beside the other names lies a field that covers them and says the name itself. iOS calls the button of a date "Tarih Seçici", so its name is now read out before it.

The same run left three findings. In Para ekle "TL" is hidden and stands beside the field, not in it; by the same rule that is ours, but nobody has tried the repair yet. Para ekle's explanation "may be clipped", but the recording shows it whole at every text size. "Fon" in Özet lies above the edge of the display. The last two are exceptions now.

What nobody checks is whether a text below the first page is cut off. The pictures show it, and the heights are measured, but no test fails for it.

### What each job takes

| Job | Machine | Waited | Took |
|-----|---------|--------|------|
| The unchanged demo, 10 pictures (52649346059) | `xcode-27` | | 10 min 29 s |
| The same on iOS 26 (52676557559) | `macos-26` | | 10 min 19 s |
| 15 pictures of a finished app (52682658358) | `macos-26` | 4 s | 9 min 30 s: boot 2 min 8 s, pictures 5 min 6 s |
| 18 pictures inside the App job (52682546320) | `xcode-27` | | build 1 min 4 s, boot 3 min 31 s, pictures 9 min 45 s |
| 75 pictures, large iPhone (52685113299) | `macos-26` | | pictures 12 min 30 s |
| 83 pictures and the Home Screen, small iPhone (52687650605) | `macos-26` | 5 s | 21 min |
| 75 pictures and the Home Screen, iPhone SE (52695975182) | `macos-26` | 1 min | 16 min |
| Tests, and 25 screens audited at the normal text, some pages repeatedly (52687650605) | `xcode-27` | 13 s | 43 min: tests and audits 35 min, of which audits 22 min |
| 13 screens audited at the largest text, then the simulator hung (52687650605) | `macos-26` | 1 min | audits 39 min, 12 of them for one start of the app |
| 25 screens audited at the largest text, eight of them for 20 pages (52697890007) | `macos-26` | | 52 min: boot 2 min, audits 46 min for 207 pages |
| 81 pictures, large iPhone (52697890007) | `macos-26` | | 19 min |
| 25 screens audited at the normal text, 40 pages, keyboard closed (52707617621) | `xcode-27` | 5 s | 24 min |

Both kinds of machine have a load of 200 to 480 while a simulator runs. The gain of `macos-26` is that it takes work off `xcode-27`.

### Plan, 22:05: getting the last run green

The owner's end instruction is to leave `night` green, and it is red for two reasons that lie in the tests and in the simulator. The app's code stays as it is, so the pictures and the reviews stay valid. No test gets easier: an audit that breaks down is still a failure, and no test is repeated until it passes.

| Problem | Change |
|---------|--------|
| A swipe that gets lost looks like the end of a screen (Özet, run 52771219805) | `eachPage` looks a second time, which shows a late swipe, and then swipes a second time. Only when nothing has moved by then has the screen ended. The log says when the repeat was needed. |
| The exception for two texts on Özet never applies | It compares the rounded frame, as the log prints it. |
| After a breakdown the next try meets the same dead simulator, and `xcodebuild` waits ten minutes for diagnostics | `audit.sh` gives each try a time limit, restarts the simulator before the next one, and asks for no diagnostics. This only gets more screens looked at; the job stays red. |
| The app stalled five times, and nobody knows what it was doing | `watch-stalls.sh` records the app's stack and the busiest processes whenever the test log is silent for 25 seconds. If the main thread stands in our code, that is a bug to fix. |
| Three stalls fell into minutes in which iOS started dozens of its own processes, about five minutes after the boot | `settle.sh` waits after the boot until the Mac has been quiet for a minute. It never fails. |

### Plan, 03:20 on 31 December: the audit that broke down twice in the same place

[Run 52839254408](https://github.com/mertefesensoy/sip/actions/runs/52839254408) is green except for the first half of the audits at the largest text. That job broke down in attempts 3 and 4 with the same steps: the audit of Borç kaydı (`borc-kaydi`), page 3, doesn't finish; our own measurement takes over and the screen is done; then the simulator can't end the app to start the next screen ("Failed to terminate"), and the test is over. The second try, in a restarted simulator, looked at the five screens that were left and found nothing. All 13 screens were looked at, but a breakdown is a failure.

| Breakdown at the largest text | An audit that didn't finish shortly before |
|---|---|
| 52687650605, all 25 screens | Yes: `varlik`, pages 4 and 8, one screen before |
| 52771219805, first half | Yes: `borc-kaydi`, page 3; the next screen took 104 seconds instead of 19, then the end |
| 52839254408, attempts 3 and 4 | Yes: `borc-kaydi`, page 3, directly before |

It isn't certain to happen: run 52697890007 went on after the same page, and after `borc`, page 7, which doesn't finish either, every run went on. Why the audit doesn't finish there and why the simulator then fails is unknown.

**Change:** at the largest text `audit.sh` looks at `borc-kaydi` last, so no app has to start after it. The screens, the questions and the rule that a breakdown is a failure stay the same. This avoids the cause; it doesn't remove it.

**It worked:** in [run 52869338767](https://github.com/mertefesensoy/sip/actions/runs/52869338767) the first half went through its 13 screens in one try, without a finding. The audit of `borc-kaydi`, page 3, again didn't finish.

**The same run, second half:** one finding, "Contrast failed" for the button "Hedefi kaldır" on page 2 of the goal form. It is a false alarm. The swipe stopped 34 points higher than in the runs before, so the display's lower edge cut through the word, and the audit judged half letters. The picture of that page measures 5.6 to 1, the earlier runs had the whole word on page 2 without a finding, and so has page 3 of this run.

| Change | Why it lowers nothing |
|---|---|
| A new exception: a text that is cut by the display's edge is accepted when the same run's picture measures at least 4.5 to 1 | It is the rule that already holds beside a bar, for the other place where the audit sees half letters. The number is what WCAG asks for. A text with less contrast fails there as before, and so does one that can't be measured |

A restart would only have hoped for a better place to stop.

**The first half was red all the same,** although its audit was green: putting the pages together ran into its limit of eight minutes. Before, a restarted simulator had always stood between the unfinished audit and that step, and it took half a minute. Now the job ends the simulator's processes right after the audit and prints which of them were busy. The audit's result is fixed by then.

**The app job was red too,** although 174 core, 135 app and 29 interface tests passed: the audit at the normal text had looked at 20 of 25 screens without a finding when my limit of 25 minutes per try ended it. The same screens took about 35% longer than on the Mac before, which had needed 20 minutes. The limit is there to notice a frozen simulator and says nothing about the app; it was set when all screens took 14 minutes. It is 40 minutes now, the step has 60 and the job 110.

**Not done:** a third attempt with the same order, which would only be hoping for luck; and letting the job pass when a later try has looked at everything, which would lower a gate.

### Plan, 05:45 on 31 December: Ayrıntılar doesn't open

[Run 52880205005](https://github.com/mertefesensoy/sip/actions/runs/52880205005) is red for one reason. In the first half at the largest text the app hung twice while it opened Ayrıntılar: no idle app for 60 seconds, then "process main thread busy for 30.0s". The third try opened it in 15 seconds and found nothing. All other screens opened every time.

| Try | Before it | What it is worth |
|---|---|---|
| 1 | Nine screens at the usual pace. The audit of `borc`, page 7, hadn't finished, five screens earlier | The real sign: no other screen has ever hung like this |
| 2 | `borc-kaydi`, whose third page never finishes | Little: a new app after that one is known to fail. `audit.sh` put the hung screen behind `borc-kaydi`, which was my mistake |

With three of 33 test runs on 30 December that is too often for one screen to call it a slow Mac. A restart would only hope. **Nobody has seen what the app was doing:** the recorder ran beside the interface tests only, not beside the audits. The one stack of a stall that exists, from 07:47 in run 52702595350, is of another screen and shows XCTest writing its log, which has been off since.

| Step | What |
|---|---|
| 1 | `audit.sh` keeps `borc-kaydi` last in every try, with the screen that hung before it. A hang stays a failure |
| 2 | `watch-stalls.sh` runs beside every try of the audits, and its records are uploaded with their logs |
| 3 | A probe on a branch of its own, on two Macs, with the very build of this run: Ayrıntılar opened again and again at the largest text, with the recorder on. First it records a healthy app, because the recorder has only been tried with fakes |

What follows from the probe: SwiftUI's layout, accessibility or our code on a busy main thread is a fault of the app, to be repaired with that stack as proof. A blocked or starved app is the machine, and then a restart is allowed. If it doesn't hang in 30 to 40 openings, the probe ends, one full run follows with steps 1 and 2, and MORNING.md says that the hang is unexplained.

### Plan, 09:30 on 31 December: two false alarms on Ayrıntılar

Opening Ayrıntılar 91 times in a row ([run 52901273227](https://github.com/mertefesensoy/sip/actions/runs/52901273227)) gave three findings that single audits had never shown. Another run of 90 openings gave the first of them once. Both would turn `night` red now and then.

| Finding | How often | What the picture says | Change |
|---|---|---|---|
| "Kâr / zarar", contrast, page 3 | 1 of 91 and 1 of 90 | 21.0 to 1. The text ends 18 points above the tab bar | `isBesideBar` assumed that iOS's fade reaches 16 points beyond a bar. Measured on Ayrıntılar, Yatırım and Aylar (iPhone 17e, iOS 26.5, largest text), it begins 23 points above the tab bar. The rule now says 24 there and stays at 16 under a title, where nothing was measured. It still asks for 4.5 to 1 in the same run's picture |
| "Hedef hesabı", clipped text, page 1 | 2 of 91 | Whole, with all its letters, at the largest text | The audit makes the same mistake without naming a text, and that is accepted already. Now also with this name, but only at the full height and width of the whole line |

What this doesn't cover: any other text, any other page, and "Hedef hesabı" itself as soon as it gets narrower or lower. The slow opening is not touched by this: a session of its own, on `agent/ayrintilar-hang`, looks for its cause.

### Plan, 16:20 on 31 December: the findings of the runs with the search

[Run 52962035795](https://github.com/mertefesensoy/sip/actions/runs/52962035795) (the new design with the search) and [run 52962560853](https://github.com/mertefesensoy/sip/actions/runs/52962560853) (the same with the table and the taps) failed only in the audits.

| Finding | What the picture says | Change |
|---|---|---|
| "Kayıtlarda ara", clipped text, on Aylar and in a search, at both sizes | Whole, but at the largest text it touches the end of the field | A real weakness: the text is now "Kayıt ara" |
| "Metni sil", 21 points, in a search | iOS's own button to clear its search field | Accepted by name, only there. An app can't change it |
| "Varlıklarının toplamı 284.500 TL", contrast, Özet at the largest text, in one of the two runs | 12.5 to 1, white on the lake. It stands 24 points under the title, so the rule for texts beside a bar doesn't reach it | Accepted by name, and only when the same run's picture has 4.5 to 1. The 16 points under a title stay, because nobody has measured iOS's fade there |
| Text without an element, on three forms | The names "Tür" and "Para birimi" can be seen, but VoiceOver had no element for them | A real fault, [repaired](2026-12-31-shore-and-bead.md) |

### Plan, 19:00 on 31 December: a tab nobody could read, and no test said so

A reviewer found that in light mode on iOS 26.5 the selected tab "Hedef" is almost black on a dark pill. The interface test that measures this label runs on iOS 27.2 only, where the glass stays lighter.

| What | Result |
|---|---|
| `scripts/ci/tab-labels.py` measures the selected tab's name in every picture with a tab bar, in the job that makes the contact sheets. Below 4.5 to 1 the run is red | On the pictures of [run 52962035795](https://github.com/mertefesensoy/sip/actions/runs/52962035795) it names the nine faulty ones, with 2.63 to 1, and no other. The next lowest has 5.7 |
| The same on the green run of `night`, [52947197388](https://github.com/mertefesensoy/sip/actions/runs/52947197388) | Every label has at least 4.8. So the fault came with the new design and was never on `night` |

The strip it measures lies at a place that was read from pictures of iOS 26.5. If iOS moves the bar, the numbers mean nothing until somebody measures the place again.

### Plan, 22:45 on 31 December: a warning about contrast that names nothing

The first full run of the new design on `night` ([53021719002](https://github.com/mertefesensoy/sip/actions/runs/53021719002)) had one finding: on the first page of Kayıt at the largest text on iOS 26.5, the audit doubts the contrast of something and doesn't say of what. No text lies under a bar there, which was the only explanation accepted so far.

I measured every text of that page in the full picture of the same run:

| Text | Contrast | On the display |
|---|---:|---|
| "TL" and "= 3.250 TL" | 5.3 to 1 | whole |
| "Gider" and the tick | 6.0 to 1 | whole |
| The amount and four categories | 18.8 to 1 and more | whole |
| "Kredi kartı ödemesi" | 1.2 to 1 | 2 of its 156 points: the line above the row, and none of its letters |

So the last one is the likely cause, though the audit never says so. It comes whole on the next page, where the audit has nothing to say about it.

| Step | Why |
|---|---|
| A new exception. It holds only when the audit names nothing, a text shows less than 4 points at the edge, **and every other text on the display has 4.5 to 1 in the picture of that moment** | The rule measures the page each time instead of trusting this one look. A text that can't be measured counts as too pale |
| On a throwaway branch: Kayıt untouched, and Kayıt with "= 3.250 TL" in a pale grey | The first has to pass and the second has to fail, or the rule lets a real fault through |
| Then once more on `night` | |

**Result** ([run 53027589710](https://github.com/mertefesensoy/sip/actions/runs/53027589710)): the untouched page passes, and the log gives this reason. With "= 3.250 TL" at 1.9 to 1 the page fails twice, once for that text by name and once for the warning without a name. So the rule doesn't hide a real fault.

**Why not leave more room under the row instead?** Then the next list or another iPhone puts another row there. The app is right as it is.

## 7. Related Docs

- [Continuous integration](../process/CI.md)
- [ADR-0040](../architecture/adr/0040-pictures-wait-for-the-app.md) and [ADR-0041](../architecture/adr/0041-pictures-on-ios-26.md)
- [Test strategy](../testing/TEST-STRATEGY.md)

