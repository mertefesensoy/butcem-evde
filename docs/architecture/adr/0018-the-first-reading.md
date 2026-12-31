---
id: ADR-0018
title: The file is read beside the screen when the app starts
status: proposed
date: 2026-12-31
owner: Mert Efe Şensoy
related: [SRS, ADR-0016, ADR-0100]
---

# ADR-0018: The file is read beside the screen when the app starts

## Context

On 31 December the owner asked for a loading animation and a skeleton. Until then the app read its file before it drew anything, so there was no moment in which either could be seen. Reading was measured on a Mac runner in a release build: 0.4 ms with 139 records, 28 to 47 ms with 10,000 and about 0.2 s with 50,000.

## Decision

- The first reading happens on another thread. Until it has ended, `AppModel.isLoading` is true.
- In that time nothing is known about the person. The ledger is empty, nothing can be changed, saved, backed up or restored, the widgets keep their figures, the waiting reminders stay, and Siri waits.
- The store itself refuses to save until it has taken the result over, whatever the app does.
- "Yeniden dene" and the reading after an unlock stay on the main thread. They are one short reading, and the page that explains the problem must not disappear and come back.
- The sample never waits.
- A skeleton appears only when the reading takes longer than about 200 ms. Before that the plain background of the launch screen stays.

## Consequences

- With the records of a normal person the skeleton is practically never seen. It is there for a very large file or a very busy phone.
- Everything that uses the ledger without a person has to respect `isLoading`: widgets, reminders, Siri. `AppTests/LoadingTests.swift` holds the first reading and checks each of them.
- What arrives in that moment must not be lost: a tapped widget, a new day, an unlocked phone.

## Alternatives considered

- **Keep reading before drawing.** Simplest, and as fast for nearly everyone. There could be no skeleton at all.
- **Read beside the screen only when the file is large.** Two ways to start, and the rarely used one would be the one with the risk.
- **Show the skeleton at once, for a minimum time.** The app would make a person wait for an animation.
