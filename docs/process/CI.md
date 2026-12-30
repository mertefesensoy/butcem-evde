---
id: CI
title: Continuous integration
status: draft
date: 2026-12-30
owner: Mert Efe Şensoy
related: [TEST-STRATEGY]
---

# Continuous integration

There is no Mac on this project ([CON-001](../srs/SRS.md#con-001)), so GitHub Actions is the only compiler for the app.

| Workflow | Runs on | What it does |
|----------|---------|--------------|
| `ci.yml`, Checks | Linux | Project file, texts, documents, contrast, brand |
| `ci.yml`, MoneyCore | Linux, `swift:6.4-noble` | The core's tests, warnings as errors |
| `ci.yml`, App | `xcode-27` | Build without warnings, text coverage, unit and UI tests. On `night` always; on `agent/**` when the last commit message contains `[ios]` |
| `baseline.yml` | Linux and `xcode-27` | The unchanged demo, only when it or the workflow changes |

- Pushes to `night` and `agent/**` run it; a newer push cancels the older run, including one that has just been given a machine. A commit that changes only documents gets `[skip ci]`.
- macOS runners are free because the repository is public. About five jobs run at once, so batch pushes.
- **Compile first, boot later.** On image `20261216.0451.1` a booted iOS 27 simulator keeps the 3-core machine overloaded, compiles run about ten times slower, and the iOS 27.0 runtime can hang ([runner-images 15609](https://github.com/actions/runner-images/issues/15609), [15553](https://github.com/actions/runner-images/issues/15553)). So jobs build without a simulator, use Xcode 27.2 with the iOS 27.2 runtime as GitHub's maintainers suggest, boot one simulator at a time, and upload the build before they boot it.
- Pictures wait until two in a row are identical, not for a fixed time (`scripts/ci/pictures.sh`).
- The image has only iOS 27 simulators. Support for iOS 17 is checked by the compiler and nothing else.

## Backlinks
<!-- backlinks:start -->
- [Şıp: read this first](../../CLAUDE.md)
- [Documentation map](../README.md)
- [The unchanged demo on the iOS SDK](../implementations/2026-12-30-demo-baseline.md)
- [Requirements traceability (generated)](../testing/TRACEABILITY.md)
<!-- backlinks:end -->
