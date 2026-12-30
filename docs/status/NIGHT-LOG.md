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

**Now:** wave 1, ground, isn't finished: no macOS runner has built anything yet. The parts of wave 2 that need no iOS build have started ([deviation](#deviations)).

| Time | What landed | CI | Next |
|------|-------------|----|------|
| 03:34 | The owner chose a public repository and the full scope | | Starting commit |
| 03:36 | `main`: the demo, brand drawings and skills. `night`: the demo's baseline workflow | [Baseline](https://github.com/mertefesensoy/sip/actions/runs/52647267974): core tests passed on Linux with Swift 6.3; the iOS job waited for a runner | Documents and the project skeleton |
| 03:46 | The skeleton: documents, project file, texts, CI | Checks and MoneyCore green on Linux (Swift 6.4). One iOS job got a machine after 2 seconds and was cancelled by the next push 13 seconds later | Fewer pushes |
| 03:51 | Both iOS jobs rewritten: compile first, then boot one iOS 27.2 simulator | [Baseline](https://github.com/mertefesensoy/sip/actions/runs/52649346059), [CI](https://github.com/mertefesensoy/sip/actions/runs/52649346004): iOS jobs queued since 03:51 | Core, design and brand agents |

## Deviations

- **Wave 2 began before wave 1 was finished** (03:56). The brief says nothing else starts before the demo's baseline build is green. The iOS jobs had been waiting for a machine since 03:36, and the brief also says to log a block and do other work. So only work that doesn't depend on the missing evidence started: `MoneyCore`, which is compiled on Linux, the design tokens and screen briefs, and the brand drawings and sound. The screens wait until the skeleton has compiled on iOS.

## Runner problems

- The `xcode-27` image `20261216.0451.1` is overloaded as soon as an iOS 27 simulator boots, and its iOS 27.0 runtime can hang: [runner-images 15609](https://github.com/actions/runner-images/issues/15609), [15553](https://github.com/actions/runner-images/issues/15553). GitHub has merged a fix but not released it.

## Backlinks
<!-- backlinks:start -->
- [Şıp: read this first](../../CLAUDE.md)
- [Documentation map](../README.md)
- [The night build, plan](../implementations/2026-12-30-night-plan.md)
<!-- backlinks:end -->
