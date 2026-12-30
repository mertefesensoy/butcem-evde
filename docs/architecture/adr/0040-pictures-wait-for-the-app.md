---
id: ADR-0040
title: The app says which screen is up, and the pictures wait for it
status: proposed
date: 2026-12-30
owner: Mert Efe Şensoy
related: [CI, ARCHITECTURE, TEST-STRATEGY]
---

# ADR-0040: The app says which screen is up, and the pictures wait for it

## Context

People judge the screens from pictures, because nobody here can run the app. The first script waited until two pictures in a row were identical. On a slow runner that let through two white launch screens as Hedef and Yatırım ([run 52676557559](https://github.com/mertefesensoy/sip/actions/runs/52676557559)). A picture taken from outside also can't tell a sheet from the tab behind it.

## Decision

- Every screen and sheet calls `.ready(.<name>)`. In a DEBUG build that adds an invisible element `ready` for the interface tests, and with `-still 1` it writes the screen's name to `tmp/ready.txt`, because `simctl` can't read accessibility.
- `scripts/ci/screens.sh` takes the pictures with `simctl`. A picture counts when the app has named that screen, two in a row are identical, it isn't blank, and no other screen in the same look gave the same one. Otherwise the job fails.
- The list of screens isn't kept anywhere: `scripts/ci/screens.mjs` finds the calls in the code. The audits use the same list.
- An unknown name in `-tab` or `-sheet` stops the app.

## Consequences

- A new screen is photographed and audited from the commit in which it calls `.ready`.
- A screen that never calls it isn't photographed. `node scripts/ci/screens.mjs` lists those.
- Release builds contain none of this; `scripts/ci/check-release.sh` looks for it in the finished program.

## Alternatives considered

- **Pictures from an interface test.** It sees `ready` without a file, but each picture then needs the test runner as well, on a machine that is already overloaded, and only the machine that built the tests can run them easily. The audits do keep a picture of each page they scroll through, because only a test can scroll.
- **A fixed wait,** as in the demo. On these machines one picture took between 9 and 238 seconds.

## Backlinks
<!-- backlinks:start -->
- [Architecture decision records](README.md)
- [Launch options, pictures, audits and the no-network check](../../implementations/2026-12-30-ci-and-pictures.md)
- [Continuous integration](../../process/CI.md)
<!-- backlinks:end -->
