---
id: PARALLEL-WORK
title: Working in parallel
status: draft
date: 2026-12-30
owner: Mert Efe Şensoy
related: [CI, TEST-STRATEGY, ARCHITECTURE]
---

# Working in parallel

Several sessions work at once, each in its own worktree and on its own branch. One of them, the lead, integrates.

## 1. Start

```bash
git fetch origin night
git switch -c agent/<area> origin/night
git merge-base --is-ancestor origin/night HEAD && echo based on night
```

Set nothing else up. The commit identity is already configured for this repository.

## 2. Files

- **Change only the files your brief gives you.** If you need a change elsewhere, say so in your report, or build it on your side of the line.
- The lead alone edits `scripts/xcode/`, `Sip.xcodeproj`, `Shared/Localizable.xcstrings`, `DESIGN.md`, `CHANGELOG.md`, `docs/README.md`, `docs/roadmap/`, `docs/srs/`, `docs/status/` and `docs/architecture/adr/README.md`.
- While the screens were being built, `App/Placeholders.swift` held a stand-in for each missing part, and everybody deleted their own. It is gone since every part is there.
- `demo/` is never edited, and nobody deletes a file they didn't create.
- Texts: write `Text("Türkçe metin")` in Swift and add the same key to your own `Strings/<area>.json`, as `"Türkçe metin": {}`. The key uses `%@` and `%lld` where Swift interpolates. The rules are at the top of `scripts/strings/build.mjs`. In packages and shared code, use `String(localized:bundle:)` only with the main bundle.
- Decisions that weren't in your brief become an ADR with status `proposed`, numbered from the range for your area in the [index](../architecture/adr/README.md). Never write that the owner approved something.

## 3. The loop

There is no Swift on this machine, so CI is the compiler.

```bash
git add <new files> && git commit -m "feat(area): why (FR-XXX-000)" -- <paths>
git push -u origin HEAD
bash scripts/ci/watch.sh 9 Linux     # MoneyCore, about two minutes
bash scripts/ci/watch.sh 9 iOS       # the app; exit code 2 means still running, run it again
```

- Read your code twice before pushing: a wrong guess costs a queue place, not a second. Look an API up instead of guessing.
- **macOS machines are scarce tonight.** The iOS job runs on your branch only when the last commit's message contains `[ios]`. Ask for it when you have something worth compiling, and don't push again while it waits or runs: a newer push cancels it. About five macOS jobs run at once for everybody.
- Never use `git add -A`, `git commit -a`, `--force`, `--amend` on a pushed commit, or a rebase.
- Commit messages carry no attribution lines of any kind.
- If something is refused or blocked, don't look for another way to the same result. Report it and do other work.

## 4. Finish

1. `git fetch origin night && git merge -m "Merge night into agent/<area> [ios]" origin/night`, then `node scripts/strings/build.mjs --write` and `node scripts/docs/check-docs.mjs --write`. The catalog, backlinks and traceability are generated: on a conflict in one of them take either side and run the scripts again.
2. Push, with `[ios]` in the last commit's message, and get CI green **on that commit**, the iOS job included.
3. Write your record in `docs/implementations/` from the [template](../implementations/_TEMPLATE.md).
4. Report: the green commit and its CI link, what works, what you couldn't verify, decisions you took, requests for files you don't own. Say plainly what is not done.

Don't merge into `night`. The lead does that, with `--no-ff`.

## Backlinks
<!-- backlinks:start -->
- [Documentation map](../README.md)
<!-- backlinks:end -->
