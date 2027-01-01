# Bütçem Evde: read this first

A personal budget, savings and instalment app for iPhone, in Turkish only. The repository is `mertefesensoy/butcem-evde`, called `sip` until 1 January 2027. The Xcode targets, the code and the folder on the owner's computer keep that first name. The night build of 2026-12-30 is over and its last full run is green: read [MORNING.md](MORNING.md) first, then the [night log](docs/status/NIGHT-LOG.md).

- **The rules come from `demo/`,** the original demo. It is kept exactly as received; never edit it.
- **No Mac.** Every iOS build, test and picture comes from GitHub's `xcode-27` runner ([CI](docs/process/CI.md)).
- **Nobody edits these by hand:** `Sip.xcodeproj` (`scripts/xcode/project.mjs`), `Shared/Localizable.xcstrings` (`Strings/*.json` and `scripts/strings/build.mjs`), backlinks and traceability (`scripts/docs/check-docs.mjs --write`), and whatever `scripts/brand` and `scripts/design` generate.
- **Backup keys and stored Turkish words are a file format,** shared with the web version. Labels are separate.
- **Permanent rule: every release opens the files of all earlier ones** without losing or silently changing anything ([ADR-0029](docs/architecture/adr/0029-every-release-opens-older-files.md)). Never edit the files in a release's folder under `Fixtures/releases` by hand, never change those of a release that is out, and follow the [release checklist](docs/process/RELEASE.md).
- **The name is "Bütçem Evde",** never "Butcem Evde" where a person can see it. `scripts/brand/name.mjs` also refuses the old name "Şıp" outside its own list. A wallet or a ₺ only in the app icon and store pictures.
- **Turkish only:** no English text in the app or the store. Code and documents are in English.
- Never advice on what to buy or sell.
- How work is done: [CONTRIBUTING.md](CONTRIBUTING.md). What it looks like: [DESIGN.md](DESIGN.md).
