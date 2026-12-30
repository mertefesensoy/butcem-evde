# Şıp: read this first

A personal budget, savings and instalment app for iPhone, in Turkish and English. The night build of 2026-12-30 is in progress: read the [night log](docs/status/NIGHT-LOG.md) first, then the [plan](docs/implementations/2026-12-30-night-plan.md).

- **The rules come from `demo/`,** the owner's father's app. It is kept exactly as received; never edit it.
- **No Mac.** Every iOS build, test and picture comes from GitHub's `xcode-27` runner ([CI](docs/process/CI.md)).
- **Nobody edits these by hand:** `Sip.xcodeproj` (`scripts/xcode/project.mjs`), `Shared/Localizable.xcstrings` (`Strings/*.json` and `scripts/strings/build.mjs`), backlinks and traceability (`scripts/docs/check-docs.mjs --write`), and whatever `scripts/brand` and `scripts/design` generate.
- **Backup keys and stored Turkish words are a file format,** shared with the web version. Labels are separate.
- Never "sip" or "şip" where a person can see it. Never advice on what to buy or sell.
- How work is done: [CONTRIBUTING.md](CONTRIBUTING.md). What it looks like: [DESIGN.md](DESIGN.md).
