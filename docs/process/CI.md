---
id: CI
title: Continuous integration
status: draft
date: 2026-12-30
owner: Mert Efe Şensoy
related: [TEST-STRATEGY, ADR-0040, ADR-0041]
---

# Continuous integration

There is no Mac on this project ([CON-001](../srs/SRS.md#con-001)), so GitHub Actions is the only compiler for the app.

| Workflow | Runs on | What it does |
|----------|---------|--------------|
| `ci.yml`, Checks | Linux | Project file, texts, documents, contrast, brand, no network |
| `ci.yml`, MoneyCore | Linux, `swift:6.4-noble` | The core's tests, warnings as errors |
| `ci.yml`, Files of earlier releases | Linux, `swift:6.4-noble` | Builds the core of every release from its own commit, lets it write its sample files, and compares them with the repository ([release checklist](RELEASE.md)). That today's code opens them is tested in MoneyCore and App |
| `ci.yml`, App | `xcode-27` | Builds without warnings with the iOS 27 SDK, checks text coverage, runs the core's tests on the Mac, then on iOS 27.2 the unit and interface tests, and after them the audits |
| `ci.yml`, Pictures | `macos-26` | Opens the app of that same build on iOS 26.5 and takes the pictures |
| `baseline.yml` | Linux and `xcode-27` | The unchanged demo, only when it or the workflow changes |
| `testflight.yml` | `xcode-27` | Signs the app and sends it to TestFlight. By hand only, from `main`, after the owner approves ([record](../implementations/2027-01-01-testflight.md)) |

- The App and Pictures jobs run on `night`, and on `agent/**` when the last commit message contains `[ios]`. Everything else runs in every push.
- Pushes to `night` and `agent/**` run `ci.yml`; a newer push cancels the older run, including one that has just been given a machine. A commit that changes only documents gets `[skip ci]`.
- macOS runners are free because the repository is public. About five jobs run at once, so batch pushes.
- **Compile first, boot later.** On image `20261216.0451.1` a booted iOS 27 simulator keeps the 3-core machine overloaded, compiles run about ten times slower, and the iOS 27.0 runtime can hang ([runner-images 15609](https://github.com/actions/runner-images/issues/15609), [15553](https://github.com/actions/runner-images/issues/15553)). So jobs build without a simulator, use Xcode 27.2 with the iOS 27.2 runtime as GitHub's maintainers suggest, boot one simulator at a time, and upload the build before they boot it.
- The image has only iOS 27 simulators. Support for iOS 17 is checked by the compiler and nothing else.
- A job that gets no machine is cancelled after 15 minutes with "The job was not acquired by Runner". Ask again with `gh run rerun <id> --failed`, not with a push.
- **Several branches share the five Macs.** On 31 December two runs held all of them, "App (iOS)" of a third queued for over 48 minutes, and its picture job had given up waiting after 25. That job waits on Linux, so it may now wait for three hours.

## Pictures

A screen is photographed as soon as it calls `.ready(.<name>)` ([ADR-0040](../architecture/adr/0040-pictures-wait-for-the-app.md)). `node scripts/ci/screens.mjs` lists what is built and what isn't. The names are in `App/Debug/LaunchOptions.swift`.

**The pictures show iOS 26, the tests run on iOS 27.** The app is the same build, made with the iOS 27 SDK. Machines with iOS 27 are the scarce ones, so they only build and test ([ADR-0041](../architecture/adr/0041-pictures-on-ios-26.md)). What iOS 27 draws differently isn't in the pictures. The artifact `pages`, which the audits make, does show iOS 27.

| You want | Do this | You get |
|----------|---------|---------|
| Your own screens | `[ios]` in the last commit message on `agent/**` | Small iPhone |
| Every device | `[pictures]` in the last commit message, or a push to `night` or `agent/join` | Small (17e), large (17 Pro Max) and iPhone SE |

Every device gets every built screen in Turkish: light, dark, and light with the largest text. The small iPhone adds the widgets (`araclar`) and the signature moment as one strip (`moment`). The small iPhone and the SE add the Home Screen with our icon and its label (`home-screen`), light and dark. That step puts our icon first and starts the Home Screen again. When it hangs, the simulator is booted again, twice at most; a picture without our icon's colours in the first place, or with another app's name under it, is a failure and goes to `failed`. The pictures are uploaded before that step and again after it: on 31 December the Mac hung in it ([run 52937911694](https://github.com/mertefesensoy/sip/actions/runs/52937911694)), even its limit of 15 minutes didn't end it, and 13 minutes of finished pictures were lost with the machine.

```bash
gh run list --branch agent/goal --limit 3                          # find the run
gh run download <run id> -n contact-sheets -D <an empty folder>    # one sheet per screen
gh run download <run id> -n pictures-small -D <an empty folder>    # the originals; also -large and -se
gh run download <run id> -n pages -D <an empty folder>             # iOS 27: each screen from top to bottom
```

Look at `_overview.png` first, then at `<screen>.png`. Originals are called `<screen>-<small|large|se>-<light|dark>-tr[-xxl].png`. All show the sample ledger on 29 December 2026.

"never ready" means that the screen didn't call `.ready`, or that its sheet didn't open. "The same picture as" means that two screens look alike, usually because a sheet didn't open.

## Audits

`UITests/AccessibilityTests.swift` runs Apple's accessibility audit on the same list of screens, page by page, at the normal and at the largest text size.

| Branch | Which screens | Where |
|--------|---------------|-------|
| `agent/**` | The five tabs, and every screen that the commit message names: `fix(forms): yeni-kayit [ios]` | Both text sizes in the App job, iOS 27.2 |
| `night`, `agent/join`, or `[audits]` in the message | All | Normal text in the App job; largest text in two jobs of its own on `macos-26`, iOS 26.5, every second screen each |

- The test swipes on until the texts stay where they are, and looks at a page only when nothing moves any more. Before that, a blinking cursor made it look at the same page eight times, and it measured the contrast of texts that were still springing back.
- After each audit the test looks whether the texts still stand where they stood. If the list has moved by more than 2 points, the screen fails at once and says how far, because its end can't be trusted. On the first page it only says so.
- The audits open the app with `-nokeyboard 1`, so a form is audited as it is when the keyboard is closed. An open one hides half a form, a swipe can start on it, and the audit has findings about iOS's own keys. The form tests and the pictures do show the keyboard.
- A page takes about eight seconds. The audit gives up after 15; then each of its checks gets one more try alone, and a check that still doesn't finish is a failure with the page's name.
- "Can this text grow" and "is it cut off" are asked only at the top of a screen. For these two the audit goes through all text sizes, and a scrolled list loses its place at the first step; the audit then doubts texts that have left the display, often without naming one, and the next swipe starts far above. The recording of run 52687650605 shows it.
- The audit often says no to a text that does grow. So the test opens the screen once more at the largest text and measures: at least 1.3 times as high, or it's a failure. Below the first page it measures every text in this way, asked or not. `AUDIT not measured` names those that look different at the largest text, such as the year table in Özet.
- **No test looks for cut-off texts below the first page.** Look at `pages-largest-1` and `-2`, and at every `lineLimit` in the code.
- When the simulator hangs on a screen, XCTest ends the whole test. `scripts/ci/audit.sh` then names that screen, which is a failure in any case, restarts the simulator and goes on with the rest; the screen that hung gets its next chance last. Three tries at most. All three hangs of 30 and 31 December in the first half came one or two screens after `borc-kaydi`, whose third page the audit never finishes at the largest text, so that screen comes last there.
- **A booted simulator isn't a quiet one.** `simctl bootstatus` returned with a load of 116 to 316 on three cores in all 14 logs of 30 December that were looked at, and the tests started into that. `scripts/ci/settle.sh` waits until the load is below 10, for ten minutes at most.
- **"Timed out while evaluating UI query" or "App event loop idle notification not received" in one interface test:** the app didn't answer for a minute or more. It happened five times on 30 December on iOS 27.2, at 07:45, 08:41, 08:55, 09:01 and 14:50 UTC. In three of them (07:45 in [run 52702595350](https://github.com/mertefesensoy/sip/actions/runs/52702595350), 08:55, and 14:50 in [run 52771219805](https://github.com/mertefesensoy/sip/actions/runs/52771219805)) iOS started 40 to 50 processes of its own within two minutes, among them the ones that draw the lock screen's wallpapers, which is too much for three cores. At 09:01 there were only about 16, and 08:41 wasn't looked at. For 07:45 there is a stack, in `tests.xcresult`: XCTest was writing its own log, which is off since then. The other four left none. **Ayrıntılar was different, and there it was the app:** in 10 of 105 openings under XCTest it computed at 100% CPU for 10 to 61 seconds, while the screens beside it opened in one to three. Its page was pushed with `navigationDestination(isPresented:)` while the app started; it goes through a path since 31 December, and a test keeps it so ([cause and proof](../implementations/2026-12-31-ayrintilar-opens-slowly.md)). `scripts/ci/watch-stalls.sh` records one whenever a test or an audit is silent for 25 seconds: look at `stalls` in the artifact `ios-tests` or `audits-largest-1` and `-2` first. If the main thread stands in our code, it is a bug. If not, restart the job on the same commit. The session log inside `tests.xcresult` lists new processes (`kAXPidStatusChangedNotification`).
- What we accept is in `UITests/AuditExceptions.swift`, each with its reason. A contrast finding is accepted when the text really lies under a bar or isn't on the display at all, for an empty line, and, when a picture of the same run measures at least 4.5 to 1, for six named buttons in the navigation bar, for one named footer, for one named text on the lake of Özet, and for a text right beside a bar or cut by the display's edge.
- The name of the selected tab is measured in two places, because iOS 26 and 27 mix the glass of the tab bar differently: an interface test on iOS 27.2, and `scripts/ci/tab-labels.py` in every picture of iOS 26.5. Below 4.5 to 1 is red.
- The log says the measured contrast of every contrast finding, and on which page it was measured. It isn't measured where a text of another element lies in the same place, because then nobody can say whose colour it was. A button in the bar with something scrolled behind it is measured on the first page without that.
- "Potentially inaccessible text" without an element most likely means a text with `accessibilityHidden(true)` that no other element covers, such as a unit beside its field. Let the field cover it, or don't hide it.
- When a finding names no element, the log lists every text on that page with its place (`AUDIT on the page`).
- The artifacts `pages`, `pages-largest-1` and `pages-largest-2` show each page the audit looked at.

A screen's own journeys go into `UITests/<Area>Tests.swift`; start with `XCUIApplication.open(...)` from `UITests/Screens.swift`.

## No network

`scripts/ci/check-no-network.mjs` reads the source: only listed modules may be imported, nothing may name a networking type or a web address, and every package must be in this repository ([FR-SEC-003](../srs/SRS.md#fr-sec-003)). A link that only opens Safari says so on its line: `// network: opens in Safari`. `scripts/ci/check-release.sh` looks at the finished release build on `night` and `agent/join`, or when the commit message contains `[release]`: no networking symbols, no library that isn't Apple's, and no test code.

## Backlinks
<!-- backlinks:start -->
- [Bütçem Evde: read this first](../../CLAUDE.md)
- [Documentation map](../README.md)
- [Launch options, pictures, audits and the no-network check](../implementations/2026-12-30-ci-and-pictures.md)
- [The unchanged demo on the iOS SDK](../implementations/2026-12-30-demo-baseline.md)
- [2026-12-31 — Speed with many records, and what of a website's checklist an iPhone app needs](../implementations/2026-12-31-speed.md)
- [Every release opens the files of all earlier ones](../implementations/2027-01-01-release-files.md)
- [The name of the selected tab over the lake, on iOS 26](../implementations/2027-01-01-tab-name-ios26.md)
- [TestFlight without a Mac, and one name for the source of the rules](../implementations/2027-01-01-testflight.md)
- [Night log, 2026-12-30](../status/NIGHT-LOG.md)
- [Requirements traceability (generated)](../testing/TRACEABILITY.md)
<!-- backlinks:end -->
