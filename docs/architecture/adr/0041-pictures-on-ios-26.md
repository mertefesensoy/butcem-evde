---
id: ADR-0041
title: Pictures on iOS 26, tests on iOS 27
status: proposed
date: 2026-12-30
owner: Mert Efe Şensoy
related: [CI, ADR-0040]
---

# ADR-0041: Pictures on iOS 26, tests on iOS 27

## Context

Only the image `xcode-27` has the iOS 27 SDK, and its machines are scarce: jobs waited six minutes and longer, and some were cancelled because no machine came. The pictures took ten minutes of each of those jobs and stood before the tests.

The image `macos-26` has Xcode 26.6 and the iOS 26.5 simulator. The app that `xcode-27` had built ran there without changes: 15 pictures in five minutes ([run 52682658358](https://github.com/mertefesensoy/sip/actions/runs/52682658358)). That job got a machine after four seconds. The next one, ten minutes later, had none after four and a half minutes, so this isn't a promise.

## Decision

- `xcode-27` builds the app once, uploads it, and runs the tests on iOS 27.2.
- `macos-26` opens that same app on iOS 26.5 and takes every picture, one job per device.
- When every screen is audited, the audits at the largest text run on `macos-26` as well, with the test program that `xcode-27` built. Together with the other tests they would take about an hour on one machine.
- A Linux job waits for the app. The picture jobs start when it exists, so no Mac stands idle, and they don't wait for the tests.

## Consequences

- Pictures and test results arrive independently. A failed test doesn't cost the pictures.
- Nobody sees iOS 27's own drawing in these pictures. The audits' `pages` artifact shows it, one text size below the other.
- The pictures also prove that the app starts on iOS 26, which no other job does.

## Alternatives considered

- **Everything on `xcode-27`,** as before: one machine for 25 minutes and longer, and it is the scarce kind.
- **Build on `macos-26` too.** Its Xcode has no iOS 27 SDK, so it would be another app than the one we ship.
- **Let the Macs wait for the app themselves.** Three of them would hold machines that the build may be queuing for.

## Backlinks
<!-- backlinks:start -->
- [Architecture decision records](README.md)
- [Launch options, pictures, audits and the no-network check](../../implementations/2026-12-30-ci-and-pictures.md)
- [Continuous integration](../../process/CI.md)
<!-- backlinks:end -->
