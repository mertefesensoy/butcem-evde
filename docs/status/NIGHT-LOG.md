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

## Deviations

- **Wave 2 began before wave 1 was finished** (03:56). The brief says nothing else starts before the demo's baseline build is green. The iOS jobs had been waiting for a machine since 03:36, and the brief also says to log a block and do other work. So only work that doesn't depend on the missing evidence started: `MoneyCore`, which is compiled on Linux, the design tokens and screen briefs, and the brand drawings and sound. The screens wait until the skeleton has compiled on iOS.

## Accidents

- **07:21, two of the owner's files were overwritten.** The brand agent's first mutation check wrote to the Windows temp folder and replaced `C:/Users/senso/AppData/Local/Temp/a.exe` (from 26 December) and `C:/Users/senso/AppData/Local/Temp/o` (from 23 December). Their old contents are gone; the names look like compiler output. Both files were left as they are now. Agents no longer use that folder.

## Runner problems

- The `xcode-27` image `20261216.0451.1` is overloaded as soon as an iOS 27 simulator boots, and its iOS 27.0 runtime can hang: [runner-images 15609](https://github.com/actions/runner-images/issues/15609), [15553](https://github.com/actions/runner-images/issues/15553). GitHub has merged a fix but not released it.
- A job that gets no machine within 15 minutes is cancelled by GitHub ("The job was not acquired by Runner"). `gh run rerun <id> --failed` asks again.
- `macos-26` works as a fallback: the demo built with Xcode 26.6, passed its tests and was photographed there in 10 minutes ([run](https://github.com/mertefesensoy/sip/actions/runs/52676557559)). It has no iOS 27 SDK.

## Backlinks
<!-- backlinks:start -->
- [Şıp: read this first](../../CLAUDE.md)
- [Documentation map](../README.md)
- [The night build, plan](../implementations/2026-12-30-night-plan.md)
<!-- backlinks:end -->
