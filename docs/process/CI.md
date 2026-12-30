---
id: CI
title: Continuous integration
status: draft
date: 2026-12-30
owner: Mert Efe Şensoy
related: [TEST-STRATEGY, ADR-0040]
---

# Continuous integration

There is no Mac on this project ([CON-001](../srs/SRS.md#con-001)), so GitHub Actions is the only compiler for the app.

| Workflow | Runs on | What it does |
|----------|---------|--------------|
| `ci.yml`, Checks | Linux | Project file, texts, documents, contrast, brand, no network |
| `ci.yml`, MoneyCore | Linux, `swift:6.4-noble` | The core's tests, warnings as errors |
| `ci.yml`, App | `xcode-27` | Build without warnings, text coverage, pictures, unit and interface tests, audits. On `night` always; on `agent/**` when the last commit message contains `[ios]` |
| `pictures.yml` | `xcode-27` | The full set of pictures, on `night` and `pictures/**` |
| `baseline.yml` | Linux and `xcode-27` | The unchanged demo, only when it or the workflow changes |

- Pushes to `night` and `agent/**` run `ci.yml`; a newer push cancels the older run, including one that has just been given a machine. A commit that changes only documents gets `[skip ci]`.
- macOS runners are free because the repository is public. About five jobs run at once, so batch pushes.
- **Compile first, boot later.** On image `20261216.0451.1` a booted iOS 27 simulator keeps the 3-core machine overloaded, compiles run about ten times slower, and the iOS 27.0 runtime can hang ([runner-images 15609](https://github.com/actions/runner-images/issues/15609), [15553](https://github.com/actions/runner-images/issues/15553)). So jobs build without a simulator, use Xcode 27.2 with the iOS 27.2 runtime as GitHub's maintainers suggest, boot one simulator at a time, and upload the build before they boot it.
- The image has only iOS 27 simulators. Support for iOS 17 is checked by the compiler and nothing else.
- A job that gets no machine is cancelled after 15 minutes with "The job was not acquired by Runner". Ask again with `gh run rerun <id> --failed`, not with a push.

## Pictures

A screen is photographed as soon as it calls `.ready(.<name>)` ([ADR-0040](../architecture/adr/0040-pictures-wait-for-the-app.md)). `node scripts/ci/screens.mjs` lists what is built and what isn't. The names are in `App/Debug/LaunchOptions.swift`.

| You want | Do this | You get |
|----------|---------|---------|
| Your own screens | `[ios]` in the last commit message on `agent/**` | Artifact `pictures`: small iPhone, Turkish, light, dark and the largest text. Artifact `pages`: each screen from top to bottom at both text sizes |
| Every screen in every look | Push a branch named `pictures/<anything>`, or merge into `night` | Artifact `contact-sheets`, and `pictures-<device>-<language>` with the originals |

```bash
gh run list --branch agent/goal --limit 3                 # find the run
gh run download <run id> -n pictures -D <an empty folder>  # works while the tests still run
```

Look at `contact-sheets/_overview.png` first, then at `contact-sheets/<screen>.png`. Originals are called `<screen>-<small|large>-<light|dark>-<tr|en>[-xxl].png`. All show the sample ledger on 29 December 2026.

"never ready" means that the screen didn't call `.ready`, or that its sheet didn't open. "The same picture as" means that two screens look alike, usually because a sheet didn't open.

## Audits

`UITests/AccessibilityTests.swift` runs Apple's accessibility audit on the same list of screens, page by page, at the normal and at the largest text size. Findings we accept are in `UITests/AuditExceptions.swift`, each with its reason. A screen's own journeys go into `UITests/<Area>Tests.swift`; start with `XCUIApplication.open(...)` from `UITests/Screens.swift`.

## No network

`scripts/ci/check-no-network.mjs` reads the source: only listed modules may be imported, nothing may name a networking type or a web address, and every package must be in this repository ([FR-SEC-003](../srs/SRS.md#fr-sec-003)). A link that only opens Safari says so on its line: `// network: opens in Safari`. `scripts/ci/check-release.sh` looks at the finished release build on `night`, or when the commit message contains `[release]`: no networking symbols, no library that isn't Apple's, and no test code.

## Backlinks
<!-- backlinks:start -->
- [Şıp: read this first](../../CLAUDE.md)
- [Documentation map](../README.md)
- [The unchanged demo on the iOS SDK](../implementations/2026-12-30-demo-baseline.md)
- [Requirements traceability (generated)](../testing/TRACEABILITY.md)
<!-- backlinks:end -->
