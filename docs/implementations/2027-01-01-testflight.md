---
id: IMPL-2027-01-01-testflight
title: TestFlight without a Mac, and one name for the source of the rules
status: in-progress
date: 2027-01-01
owner: Mert Efe Şensoy
related: [CI, ADR-0002, IMPL-2026-12-30-moneycore]
---

# 2027-01-01 — TestFlight without a Mac, and one name for the source of the rules

**Status:** In progress: it has sent build 1 for internal testing; its choice "App Store" has never run
**Branch:** `agent/testflight`, `agent/table`

---

## 1. Problem / Motivation

The app has never been on an iPhone, and there is no Mac to sign it on ([CON-001](../srs/SRS.md#con-001)). GitHub's Macs can build, sign and upload it. The repository is public, so the key for that must not be readable by anybody who can read the repository.

The documents also named the source of the rules in several ways. They all say "the original demo" now.

## 2. What Changed

| File | Change |
|------|--------|
| `.github/workflows/testflight.yml` | New: builds `main`, signs it and sends it to TestFlight, by hand only. |
| `.gitattributes` | GitHub leaves the coding agent's tools out of the language bar. |
| `MORNING.md` | The steps to TestFlight without a Mac; "the original demo". |
| `docs/process/CI.md` | Names the new workflow. |
| `CLAUDE.md`, `PRODUCT.md`, `README.md`, `docs/README.md`, the SRS, ADR-0001, ADR-0002, the reviews of 31 December | "The original demo". |
| `docs/implementations/2026-12-30-moneycore.md` | Four more rows in the table of names. |

A Turkish page about the changes was deleted. Its rules are in the [requirements](../srs/SRS.md), the web version's loss of purchase rates in [ADR-0015](../architecture/adr/0015-backup-and-restore.md), and its table of names in the [record of MoneyCore](2026-12-30-moneycore.md#the-demos-names-and-ours).

## 3. Implementation Approach

- **Signed at the export, not at the archive.** An archive with automatic signing wants a development profile, which needs a registered iPhone. So the archive is unsigned and gets an ad hoc signature that only carries the app group. The export replaces it with Apple's cloud-managed distribution certificate.
- **First a file, then the upload.** The signed app is unpacked and read on the runner. Without its app group, with another identifier or another build number, nothing is sent.
- **The key is behind a door.** The four secrets belong to the environment `testflight`. A job gets them only from `main` and only after the reviewer has approved the run. The key is a file on the runner for that one job.
- **The build number is the number of the run.** Repeating a run that has already uploaded would send the same number, which Apple refuses. Start a new run instead.

## 5. Design Decisions

| Decision | Alternatives considered | Why this one |
|----------|------------------------|--------------|
| Apple's cloud-managed certificate | An own certificate and profile as secrets | Two secrets more, which expire, and the first of them needs a tool like the Mac's Keychain |
| A team key with the role Admin | App Manager or Developer; an individual key | An individual key [can't use the provisioning endpoints](https://developer.apple.com/documentation/appstoreconnectapi/creating-api-keys-for-app-store-connect-api). For the role Apple's pages give no answer; [developers report](https://developer.apple.com/forums/thread/698117) that lesser ones are refused |
| Internal testing unless the owner chooses otherwise | Internal testing only, as it was for build 1 | Nothing can be submitted by mistake, and the App Store still gets its build. Only the choice "App Store" leaves out `testFlightInternalTestingOnly`; a word the workflow doesn't know stops it |

## 6. Verification

- [x] The bundle ids, the app group, the scheme, the path of Xcode and the answer about encryption agree with the project.
- [x] `actions/checkout` is pinned to the commit of its tag v7.0.1.
- [x] The repository's checks pass.
- [x] The workflow runs, an upload accepts the key, and a build for internal testing can be exported with these options ([run 53099116798](https://github.com/mertefesensoy/butcem-evde/actions/runs/53099116798), build 1).
- [x] Both export options are valid files and differ only in that one key; tried on the PC with the workflow's own lines.
- [ ] The choice "App Store" on GitHub. Only the owner starts it.
- [ ] On an iPhone: the widgets show the app's figures. The owner wrote on 1 January 2027: "I tested build 1 on my own iPhone and everything works", and named no single function.

## 7. Related Docs

- [Steps for the owner](../../MORNING.md#to-testflight)
- [Continuous integration](../process/CI.md)
