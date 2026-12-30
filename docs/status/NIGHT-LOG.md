---
id: NIGHT-LOG
title: Night log, 2026-12-30
status: in-progress
date: 2026-12-30
owner: Mert Efe Şensoy
related: [IMPL-2026-12-30-night-plan]
---

# Night log, 2026-12-30

Times are Istanbul. Read this first after a pause, then the [plan](../implementations/2026-12-30-night-plan.md).

**Now:** the whole app is on `night`, and its full run is going: build, tests, audits and pictures. No new work starts.

| Time | What landed | CI | Next |
|------|-------------|----|------|
| 03:34 | The owner chose a public repository and the full scope | | Starting commit |
| 03:36 | `main`: the demo, brand drawings and skills. `night`: the demo's baseline workflow | [Baseline](https://github.com/mertefesensoy/sip/actions/runs/52647267974): core tests passed on Linux with Swift 6.3; the iOS job waited for a runner | Documents and the project skeleton |
| 03:46 | The skeleton: documents, project file, texts, CI | Checks and MoneyCore green on Linux (Swift 6.4). One iOS job got a machine after 2 seconds and was cancelled by the next push 13 seconds later | Fewer pushes |
| 03:51 | Both iOS jobs rewritten: compile first, then boot one iOS 27.2 simulator | [Baseline](https://github.com/mertefesensoy/sip/actions/runs/52649346059), [CI](https://github.com/mertefesensoy/sip/actions/runs/52649346004): iOS jobs queued since 03:51 | Core, design and brand agents |
| 04:11 | **The unchanged demo builds with Xcode 27.2, passes its tests and has its pictures** (iPhone 17e, iOS 27.2 simulator) | [Baseline](https://github.com/mertefesensoy/sip/actions/runs/52649346059) green. The skeleton's iOS job was cancelled after 15 minutes without a machine | |
| 07:08 | Nothing: the whole session was paused from 03:56 to 07:08, agents included | | The skeleton's iOS build, again |
| 07:16 | The skeleton compiles with Xcode 27.2 in 55 seconds, and every text it shows was found in both languages | [Run](https://github.com/mertefesensoy/sip/actions/runs/52676676406) stopped at the no-warnings check: a missing `COPY_PHASE_STRIP = NO`, now set. Its tests didn't run | |
| 07:34 | Merged: MoneyCore's rules and API with the golden numbers green, the six defects proven against the untouched demo, brand shapes, bowl, sound, colours, contrast check, nine screen briefs | [Core](https://github.com/mertefesensoy/sip/actions/runs/52678660187), [brand](https://github.com/mertefesensoy/sip/actions/runs/52679479461) and design green on Linux | iOS build of all of it |
| 07:56 | The four list screens compile without warnings | [Run](https://github.com/mertefesensoy/sip/actions/runs/52682546320): build green, pictures and tests still running | Look at the pictures |
| 07:57 | The lake compiles with Xcode 27.2; 27 app tests and the interface test pass on the iOS 27.2 simulator | [Goal, first part](https://github.com/mertefesensoy/sip/actions/runs/52681697167) green | Özet, Aylar, Yatırım, Borç |
| 08:03 | Store texts, privacy policy, support page and review notes, as drafts | `node scripts/store/check.mjs` | |
| 08:04 | All branches joined on `agent/join`: lists, goal, forms, widgets, Siri, reminders, core, brand. One run replaces five that were waiting for a machine | [First joined run](https://github.com/mertefesensoy/sip/actions/runs/52684264632) waiting | |
| 08:07 | **The owner's three decisions:** the app is called "Bütçem Evde", its icon is the lake in a frame with a ₺ wallet, and it is in Turkish only | One agent, branch `agent/butcem-evde` | Merge it, then the reviews |
| 08:07 | The core is finished: 117 tests, eleven guards broken on purpose, ten caught at once and the eleventh after a new test | [Linux run](https://github.com/mertefesensoy/sip/actions/runs/52683924226) green | An attack round by somebody else |
| 08:10 | First real pictures of Özet, Aylar, the month page, Yatırım and Borç. Looked at all of them: the golden numbers are right; figures beside bars had shrunk to half and the sample notice filled the first screen at the largest text size. Both fixed | [Run](https://github.com/mertefesensoy/sip/actions/runs/52682546320), iPhone 17e with iOS 27.2 | Pictures of the other screens |
| 08:16 | The whole app compiled for the first time with goal, forms, settings, restore, lock, undo, widgets, Siri and reminders: no errors, no warnings. `MoneyCore`'s tests ran on a Mac for the first time in the same run | [Run](https://github.com/mertefesensoy/sip/actions/runs/52685113299), Xcode 27.2 | App tests, UI tests, pictures on iOS 26 |
| 08:21 | The CSV table for a spreadsheet (Stretch, core only) is green on Linux and waits on `agent/stretch` until every Must is reviewed | [Linux run](https://github.com/mertefesensoy/sip/actions/runs/52685876200) green | Merge the new name and icon |
| 08:27 | Name, icon and Turkish only merged on `agent/join`, with the Turkish copy review on top (3 High, 18 Medium): wrong advice about loan payments and two reversed sentences in the privacy policy corrected | Checks green locally | The core attack |
| 08:28 | Nine defects in the core found by an agent who built none of it, each with a test that failed first. One of them lost every purchase rate after a sale | [Linux run](https://github.com/mertefesensoy/sip/actions/runs/52687518981) green, 171 tests | Try the layered icon |
| 08:30 | The app with the new name builds without warnings. The layered icon is accepted by `actool`, but the flat version Xcode makes from it has a bright rim that isn't in the owner's drawing: the three PNGs stay | [Run](https://github.com/mertefesensoy/sip/actions/runs/52687018975), cancelled after its build to free a Mac | |
| 08:32 | First pictures of all 25 screens on the iPhone 17 Pro Max, light, dark and largest text. Looked at all of them: right figures, nothing cut off. Defects: "Para ekle" is see-through over the lake, date rows break in two, month names print over each other at the largest text, the debt on the lake card shrinks. The one failed picture was a blinking cursor | [Run](https://github.com/mertefesensoy/sip/actions/runs/52685113299) | Fix them; reviews of design, HIG and extreme data |
| 08:33 | GitHub gave the iPhone SE no Mac within 15 minutes and cancelled its pictures | | It decides the name under the icon, so it comes back with the next joined run |
| 08:40 | Pictures of all screens on the small iPhone (390 pt), light and largest text, looked at. Nothing overlaps; form titles are cut at the largest text | [Run](https://github.com/mertefesensoy/sip/actions/runs/52685113299), old name; next build stopped by a missing argument in a test ([run](https://github.com/mertefesensoy/sip/actions/runs/52688499632)) | The reviews |
| 08:42 | Review against Apple's guidelines, by an agent who built none of it: 2 Critical. The privacy manifest didn't name the app's use of `UserDefaults`, and the app has no privacy policy inside it. The motion review's findings are repaired and wait for a second look | | Manifest corrected at 09:14; the policy page is being built |
| 09:00 | The night was meant to end here and didn't: the screens weren't green | | |
| 09:16 | **First full run of the interface tests: 9 of 17 pass.** Six of the eight failures have one cause, a real bug: on iOS 27.2 text fields with their own prompt had no name for VoiceOver. Apple's accessibility audit said the same 27 times | [Run](https://github.com/mertefesensoy/sip/actions/runs/52687650605): build without warnings, `MoneyCore` 170 tests on the Mac, app tests 103 of 104 | Name the fields |
| 09:18 | Design review: every screen 16/20 or higher in both parts, no Critical, 2 High. Attack with extreme data: no Critical, 2 High (debt names break inside a word at the largest ordinary text size; the net worth widget cuts from one million) | | Repair, highest first |
| 09:21 | The name fits under the icon on a 390 pt iPhone, light and dark. The SE is still open | Picture from the CI agent's run | |
| 09:22 | The one pull request is open, as a draft: `night` doesn't hold the app yet | [Pull request](https://github.com/mertefesensoy/sip/pull/1) | Merge `agent/join` when its tests are green |
| 09:25 | Fields named; the findings on Özet, Aylar, Yatırım, Borç and the shared rows repaired | [Run](https://github.com/mertefesensoy/sip/actions/runs/52694518166) waiting | Forms: undo and privacy page. Goal: tab label contrast and widgets |
| 09:31 | Merged on `agent/join`: every deletion since the app opened can be undone; the selected tab's label is readable over the water; audits that look at each page once; the lake card's surface crosses out no text; Siri is told the categories | [Run](https://github.com/mertefesensoy/sip/actions/runs/52695386752): `MoneyCore` green, "Checks" red because a new line used a type name with the old app name in it. The type has another name now | |
| 09:36 | Merged: the privacy policy can be read inside the app (the review's second Critical), and widgets that show large amounts at every text size | Eight checks green locally | A run with everything, and pictures on all three iPhones |
| 09:42 | Both agents' second groups compile. One warning, in the audit code, corrected | [Run](https://github.com/mertefesensoy/sip/actions/runs/52695975182): build green, tests and pictures running | |
| 09:48 | **Closing.** The owner set the goal with its stop time of 09:00, so no new work starts. Merged: the goal's rows, a release check on the finished program, audits that go on after a hanging screen. The forms agent's last group stays on its own branch until it has compiled | A rehearsal on `agent/join` with every job `night` will run | Green, then `night` |
| 09:51 | A second motion review, by an agent that built none of it: all but one of the first findings repaired, one new Medium (in a nearly full bowl the drop was a speck). Repaired, not compiled yet | | |
| 09:53 | The rehearsal and the forms agent's last group both compile without warnings | [Rehearsal](https://github.com/mertefesensoy/sip/actions/runs/52697890007), [forms](https://github.com/mertefesensoy/sip/actions/runs/52697987447): tests running | |
| 09:59 | Pictures of all 25 screens on the iPhone SE, light, dark and largest text. **"Bütçem Evde" fits under the icon**, so the label stays | [Run](https://github.com/mertefesensoy/sip/actions/runs/52695975182) | The tests of the same run |
| 10:23 | **Second full run of the interface tests: 21 of 24 pass**, with all 174 tests of `MoneyCore` and all app tests. Two failures were real: the undo bar covered the last rows of every tab, and at the largest text the keyboard covered the value the app had read. The third was the test's own mistake. All three repaired | [Run](https://github.com/mertefesensoy/sip/actions/runs/52695975182); the rehearsal found the same three ([run](https://github.com/mertefesensoy/sip/actions/runs/52697890007)) | The repairs' own run |
| 10:30 | Two groups of form improvements stay on their branches: one has two red tests, the other was never compiled | [Run](https://github.com/mertefesensoy/sip/actions/runs/52697987447) | Listed in the reviews |
| 10:41 | First complete accessibility audit of all 25 screens at normal text. Real defects: three buttons on the damaged-file page were 18 points tall instead of 44, and four form titles were cut in large text. Both repaired. Most other findings are measured to be fine; the audit code is being corrected so that it can tell | [Rehearsal](https://github.com/mertefesensoy/sip/actions/runs/52697890007), red | |
| 10:53 | The repairs' run: all three old failures pass, two new ones. One picture wasn't drawn in time by iOS. One search timed out: the system's stack dump shows the app waiting for XCTest's own log, with none of our code in it. The test now asks for less, and the picture is drawn again | [Run](https://github.com/mertefesensoy/sip/actions/runs/52702595350) | |
| 11:16 | All 25 screens on the iPhone 17 Pro Max looked at, and six pictures for the App Store. The audit at the largest text ended red after 40 minutes: on eight screens the list moved back during the audit, so it never reached the end. In the pages I could see (nine at most per screen) no text is cut except the four titles, repaired since. **The ends of these screens at the largest text are still unseen** | [Rehearsal](https://github.com/mertefesensoy/sip/actions/runs/52697890007) | A run with every repair ([run](https://github.com/mertefesensoy/sip/actions/runs/52710063799)); the audit's paging |
| 11:35 | The corrected audit went through all 25 screens at normal text and reached every end: three findings left. Two aren't on the screen as the audit sees them. One was ours: VoiceOver never said "TL" in "Para ekle". The trial also proved a defect that is repaired since: VoiceOver didn't hear the name of a date row | [Trial](https://github.com/mertefesensoy/sip/actions/runs/52707617621) | A new full rehearsal ([run](https://github.com/mertefesensoy/sip/actions/runs/52713515208)) |
| 11:41 | iPhone SE looked at again: "Para ekle" opens with its keypad on iOS 26 now. Two more form titles were cut at the largest text; shortened | [Run](https://github.com/mertefesensoy/sip/actions/runs/52710063799) | |
| 11:47 | All 174 tests of `MoneyCore`, all 132 app tests and 28 of 29 interface tests pass. The last one failed before it began: the app of the test before it couldn't be ended. Cause of this and, proven, of the failure at 10:53: XCTest makes the system write thousands of log lines to a terminal, and on a slow machine the app waits for it. Switched off for the tests | [Run](https://github.com/mertefesensoy/sip/actions/runs/52710063799) | [Trial](https://github.com/mertefesensoy/sip/actions/runs/52715070603) |
| 12:13 | **Without the system log all functions pass:** 174 tests of `MoneyCore`, 132 app tests, 28 of 29 interface tests, and the build has no warnings. The 29th, the undo bar over the list in Borç, skipped itself because the bar was gone before the slow machine could measure it; it passed in the [run before](https://github.com/mertefesensoy/sip/actions/runs/52710063799). The rehearsal passed its tests too. New pictures looked at on the small iPhone: light, dark, largest text | [Trial](https://github.com/mertefesensoy/sip/actions/runs/52715070603), its audits stopped by me because the rehearsal does the same | The rehearsal's [audits](https://github.com/mertefesensoy/sip/actions/runs/52713515208), then `night` |
| 12:31 | **Rehearsal, normal text: all 25 screens audited to their ends, four findings left.** One was made by my repair at 11:35: the audit measured the spoken "lira" in the place of the drawn "TL", so VoiceOver now simply reads "TL". The other three are mistakes of the audit: a blank line, the texts of Hedef behind the low sheet "Para ekle", and a text in the restore preview that the recording shows whole at every size. Each is an exception with its reason in `UITests/AuditExceptions.swift` | [Rehearsal](https://github.com/mertefesensoy/sip/actions/runs/52713515208) | |
| 13:16 | At the largest text one Mac ran out of its 50 minutes. Then the step for the pictures hung, I cancelled the run, and GitHub threw the log away: **those findings are lost, which was my mistake.** From now on two Macs share these audits and the log is saved first. Four more findings I expected there are checked against the recording. The large iPhone's pictures got no Mac | Same run | Everything goes to `night`, whose run is the proof |
| 13:22 | **The whole app is on `night`** (merge a4b5e3b). Its run was replaced before a Mac took it, see the next line | [Run](https://github.com/mertefesensoy/sip/actions/runs/52729982776) | |
| 13:27 | Seen in the recording of iOS 27.2 while waiting: under the chart in Özet all twelve month names stand over each other at the largest text and touch at normal text. iOS 27.2 ignores the list of months to name; iOS 26.5, where the pictures are taken, follows it. Repaired in one line | [Recording's run](https://github.com/mertefesensoy/sip/actions/runs/52707617621) | The full run on `night` with this repair |
| 13:43 | GitHub had no `xcode-27` Mac for fifteen minutes and dropped the app job. Restarted; it got one at 13:54 | [Run](https://github.com/mertefesensoy/sip/actions/runs/52730900202), second attempt | |
| 14:30 | **The app job is green on `night`** (73d1345): no warnings, 174 core, 132 app and 29 interface tests, none skipped, and 25 screens audited at normal text without an unexplained finding. The month names under the chart are right. Audits at the largest text and the pictures got no Mac and are restarted | [Run](https://github.com/mertefesensoy/sip/actions/runs/52730900202), second attempt | Largest text, pictures |
| 14:51 | All 81 pictures of the large iPhone are there and were looked at: light, dark, largest text and the six for the store. Nothing to repair | [Run](https://github.com/mertefesensoy/sip/actions/runs/52730900202), second attempt | iPhone SE, small iPhone, largest-text audits |

## Deviations

- **Wave 2 began before wave 1 was finished** (03:56). The brief says nothing else starts before the demo's baseline build is green. The iOS jobs had been waiting for a machine since 03:36, and the brief also says to log a block and do other work. So only work that doesn't depend on the missing evidence started: `MoneyCore`, which is compiled on Linux, the design tokens and screen briefs, and the brand drawings and sound. The screens wait until the skeleton has compiled on iOS.

## Accidents

- **07:20, two of the owner's files were overwritten.** The brand agent's first mutation check wrote to the Windows temp folder and replaced two files there, `a.exe` (from 26 December) and `o` (from 23 December). Their old contents are gone; the names look like compiler output. Both were left as they are now. Agents no longer use that folder.

- **07:54, a run was lost.** My push to `agent/summary` cancelled a run that had been given a machine seconds before. Since then I look at the running job before each push.

## Runner problems

- The `xcode-27` image `20261216.0451.1` is overloaded as soon as an iOS 27 simulator boots, and its iOS 27.0 runtime can hang: [runner-images 15609](https://github.com/actions/runner-images/issues/15609), [15553](https://github.com/actions/runner-images/issues/15553). GitHub has merged a fix but not released it.
- A job that gets no machine within 15 minutes is cancelled by GitHub ("The job was not acquired by Runner"). `gh run rerun <id> --failed` asks again.
- `macos-26` machines are free within seconds. An app built with Xcode 27 runs in their iOS 26.5 simulator ([trial](https://github.com/mertefesensoy/sip/actions/runs/52682658358)), so pictures move there and `xcode-27` only builds and tests.
- `macos-26` works as a fallback: the demo built with Xcode 26.6, passed its tests and was photographed there in 10 minutes ([run](https://github.com/mertefesensoy/sip/actions/runs/52676557559)). It has no iOS 27 SDK.

## Backlinks
<!-- backlinks:start -->
- [Bütçem Evde: read this first](../../CLAUDE.md)
- [Günaydın Mert](../../MORNING.md)
- [Documentation map](../README.md)
- [The night build, plan](../implementations/2026-12-30-night-plan.md)
- [Store pack](../../store/README.md)
<!-- backlinks:end -->
