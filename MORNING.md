# Günaydın Mert

> **Draft, still being filled in.** Lines marked *open* aren't done or not proven yet.

## What works

| | Evidence |
|---|---|
| Your father's demo, unchanged, builds and runs on iOS | Xcode 27.2, iPhone 17e simulator with iOS 27.2: 10 tests passed, 1 skipped (it needs a web backup file), [run](https://github.com/mertefesensoy/sip/actions/runs/52649346059). Also Xcode 26.6 with iOS 26 |
| His rules in `MoneyCore`, with every golden number unchanged | Swift 6.4 on Linux, [run](https://github.com/mertefesensoy/sip/actions/runs/52678660187) |
| The six defects, each proven against his untouched code before it was fixed | `Packages/DemoDefects`, [run](https://github.com/mertefesensoy/sip/actions/runs/52677696575) |
| Brand drawings, icon, wordmark, bowl and sound from one script, 110 colour pairs above the contrast limits | Checks in CI |
| The screens | *open* |

**Before:** ![The demo](docs/pictures/before/demo-iphone-17e.jpg)

**After:** *open*

## Waiting for your decision

| Question | My recommendation |
|---|---|
| Licence. Part of the code and all the rules are your father's, and the repository is public without a licence | Ask him first. Until then "all rights reserved" stays, which is what no licence means |
| Bundle id `com.mertefesensoy.sip` ([ADR-0004](docs/architecture/adr/0004-identifiers.md)) | Keep it, but decide before the first upload: it can't be changed after |
| Who publishes the app (see App Review below) | You, as an individual, with the notes below; a company account if Apple refuses |
| What plays the drop ([ADR-0021](docs/architecture/adr/0021-what-plays-the-drop.md)): only "Para ekle", not an investment record | Keep |
| Deleting without a question, with undo ([ADR-0023](docs/architecture/adr/0023-delete-without-asking.md)) | Keep |
| All other proposed decisions | The [list](docs/architecture/adr/README.md), marked `proposed` |

## Not verified

Nothing ran on a real iPhone, and nobody has heard the sound. iOS 17 and 18 are checked by the compiler only: the runners have simulators for iOS 26 and 27.

**Ten minutes with your iPhone:** *open*

## To TestFlight

1. Join the Apple Developer Program, or use your membership, and accept its agreements.
2. In Xcode, set your team on the `Sip` and `SipWidgets` targets; it registers the two bundle ids and the app group.
3. In App Store Connect, create the app with that bundle id and check that the name "Şıp" is free.
4. Archive, upload, answer the export question (the app has no encryption of its own).
5. Add yourself and your father as internal testers. Internal testing needs no review.

## App Review risk

Guideline 3.2.1(viii) says money management apps "should be submitted by the financial institution performing such services". 5.1.1(ix) says apps in regulated fields such as financial services should come from "a legal entity that provides the services, and not by an individual developer". (Guidelines of 16 October 2026.)

Şıp performs no financial service: it is a notebook that adds up what you type. It could still be refused. Text for the store and the review notes that says so: *open*.

## What went wrong

- **Three hours were lost.** The whole session stood still from 03:56 to 07:08. I don't know why; the computer's log shows no sleep.
- **Two files of yours were overwritten.** At 07:20 an agent's test wrote over `a.exe` (26 December) and `o` (23 December) in your Windows temp folder. The names look like compiler leftovers, but the old contents are gone. I left both files as they are.
- **I started some work earlier than you said.** While GitHub had no Mac for us, the core, design and brand work began before the demo's build was green. The reason is in the [night log](docs/status/NIGHT-LOG.md#deviations).
- **GitHub's `xcode-27` machines are scarce and slow this week** ([runner-images 15609](https://github.com/actions/runner-images/issues/15609)).

macOS minutes used: *open* (free, because the repository is public).

## Babana mesaj

> *open*
