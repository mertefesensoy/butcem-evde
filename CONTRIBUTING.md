# Contributing

How work is done in this repository, by the owner and by every Claude session. The [documentation map](docs/README.md) shows where everything else lives. The conventions come from the owner's Valentine Pomodoro.

## The sequence for every change

1. **Plan first.** For anything non-trivial, write the plan before the code.
2. **Branch** from `night` (until it is merged) or `main`: `<type>/<slug>`, or `agent/<area>` for a parallel session.
3. **Implement**, citing requirement ids from the [SRS](docs/srs/SRS.md).
4. **Test.** Tests say what they cover (`// covers: FR-NUM-002`). Guard tests get a mutation check ([test strategy](docs/testing/TEST-STRATEGY.md)).
5. **Document.** Write a record from the [template](docs/implementations/_TEMPLATE.md) and add it to the map. A significant choice gets an [ADR](docs/architecture/adr/README.md).
6. **Update** the [roadmap](docs/roadmap/ROADMAP.md) and the [changelog](CHANGELOG.md).
7. **Check:**
   ```bash
   node scripts/strings/build.mjs --write
   node scripts/docs/check-docs.mjs --write
   node scripts/xcode/project.mjs
   ```
8. **Commit** your own paths only.

## Commits

[Conventional Commits](https://www.conventionalcommits.org/): `feat(core): keep a purchase rate per lot (FR-AST-002)`. The body says why. Use `git commit -- <paths>`, never `git add -A` or `git commit -a`.

## What needs the owner

Merging into `main`, releases, signing, App Store Connect, accounts, repository settings and the licence. An ADR written without the owner stays `proposed`.

## The app's limits

Every release opens the files of all earlier ones without losing or silently changing anything ([release checklist](docs/process/RELEASE.md)).

No network calls, analytics, ads or third-party packages. No real financial data in files, logs, tests or pictures.
