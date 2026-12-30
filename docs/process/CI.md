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
| `ci.yml`, App | `xcode-27` | Build without warnings, text coverage, unit and UI tests |
| `baseline.yml` | Linux and `xcode-27` | The unchanged demo, only when it or the workflow changes |

- Pushes to `night` and `agent/**` run it; a newer push cancels the older run.
- macOS runners are free because the repository is public. About five jobs run at once, so batch pushes.
- The image has only iOS 27 simulators. Support for iOS 17 is checked by the compiler and nothing else.

## Backlinks
<!-- backlinks:start -->
- [Şıp: read this first](../../CLAUDE.md)
- [Documentation map](../README.md)
- [Requirements traceability (generated)](../testing/TRACEABILITY.md)
<!-- backlinks:end -->
