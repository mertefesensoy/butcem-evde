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

**Now:** wave 2 is on `night` except storage, backup and the pictures workflow. Next: the skeleton's tests on iOS, then the screens. About three hours were lost to a pause (03:56 to 07:08).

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
<!-- backlinks:end -->
