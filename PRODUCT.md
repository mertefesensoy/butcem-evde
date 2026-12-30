# Şıp

## Users

People in Turkey who keep their own household budget by hand: income, spending, a few investments, card instalments and one big thing they are saving for. The first of them is the owner's father, who worked out the rules in a spreadsheet and then wrote the demo. They open the app for a few seconds to write something down, and once in a while to see where they stand.

*Inferred from the demo and the build brief; not yet confirmed by an interview with a user.*

## Purpose

To answer three questions without a bank connection: what do I own once my instalments are paid, what did this month leave me, and how far am I from the thing I'm saving for.

Şıp records what a person types. It connects to no bank, moves no money and never says what to buy or sell.

## Positioning

*Damlaya damlaya göl olur:* drop by drop, a lake. Şıp is the sound of one drop landing, and "şıp diye" means in an instant. You put one in, the lake answers.

## Capabilities and constraints

- **The calculation rules are fixed.** They are the owner's father's, written down in the [requirements](docs/srs/SRS.md).
- **Everything stays on the phone.** No account, network, analytics, ads or third-party code.
- **The backup file is shared with the web version** and with the demo; its field names never change.
- **Turkish first, English in full.** Turkish uses "sen".
- **iPhone, iOS 17 and later.**

## Voice

Short and calm. State the number and stop: no praise, no scolding, no alarm, no advice.

## Brand commitments

- The name is written **şıp** in the wordmark and **Şıp** in text, never "sip" or "şip".
- The mark is one moment: a drop has just landed and the water has thrown up a column with a bead on top. It never fills, changes or stands for a value.
- Never: teardrop shapes, coins, wallets, piggy banks, rising-bar icons, a ₺ logo.

## Accessibility

VoiceOver, the largest text sizes, Reduce Motion and contrast are requirements with tests ([NFR-A11Y-001](docs/srs/SRS.md#nfr-a11y-001) to [NFR-A11Y-005](docs/srs/SRS.md#nfr-a11y-005)).

## Platform

ios

## Stack

SwiftUI, Swift 6, a UI-free Swift package for the rules. Fixed by the build brief.

## Open decisions

- The licence, since part of the code is the owner's father's.
- The organisation or person the App Store listing is published under.
