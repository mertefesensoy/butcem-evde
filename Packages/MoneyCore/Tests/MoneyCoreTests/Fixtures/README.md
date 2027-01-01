Backup files the tests open. All data in them is made up.

| File | Made by |
|------|---------|
| `sample.json` | A script that is independent of the Swift code: what `Backup.write` must give for the sample ledger on 2026-12-29 |
| `sample-before-cash.json` | The same script, before there was money in hand: no `ep`, and the current account is an asset (ADR-0019) |
| `sample-through-web.json` | The same file, opened and written again by the code in `demo/web/index.html` |
| `web-sample.json` | That code, from its own sample, on 2026-12-29 |
| `web-edge.json` | That code, from values that are hard to carry: tiny numbers, a cut emoji, quotes, line breaks |
| `releases/<release>/*.json` | That release's own code, built from its commit by `scripts/releases/samples.sh` in CI. Beside each is a `.txt`: every record and total as that release gave them. Never edited by hand ([release checklist](../../../../../docs/process/RELEASE.md)) |
