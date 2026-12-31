---
id: ROADMAP
title: Roadmap
status: in-progress
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SRS]
---

# Roadmap

## 1.0: the demo becomes Bütçem Evde

| Part | Scope | State |
|------|-------|-------|
| The demo builds on the iOS SDK, with before pictures | Must | [done](../implementations/2026-12-30-demo-baseline.md) |
| `MoneyCore`: exact numbers, purchase rates, backups | Must | [done](../implementations/2026-12-30-moneycore.md) |
| All tabs, forms and settings in the new design | Must | [done](../implementations/2026-12-30-list-screens.md) |
| The lake, the bowl and the signature moment | Must | [done](../implementations/2026-12-30-goal-lake.md) |
| Accessibility | Must | [done](../implementations/2026-12-30-review-fixes.md), and [Ayrıntılar opens quickly](../implementations/2026-12-31-ayrintilar-opens-slowly.md) |
| Face ID lock and the app switcher cover | Must | [done](../implementations/2026-12-30-forms-settings-lock.md) |
| Undo, restore preview, empty, error and full-disk states | Must | [done](../implementations/2026-12-30-forms-settings-lock.md) |
| Scripted brand kit | Must | [done](../implementations/2026-12-30-brand-and-sound.md) |
| Widgets | Should | [done](../implementations/2026-12-30-widgets-siri-reminders.md) |
| App Intents, instalment reminders | Should | [done](../implementations/2026-12-30-widgets-siri-reminders.md) |
| Store pack | Should | [drafts done](../implementations/2026-12-30-store-pack.md) |
| CSV export | Stretch | Core green and the settings row written on `agent/stretch`; waits until every Must is reviewed |
| Return after inflation | Stretch | Needs a decision: it needs the day of every purchase, and neither old backups nor the asset form have it, so today it would say "unknown" for every asset |
| iPad layout | Stretch | Not started |

## Later, not planned in detail

Live prices, iCloud, family sharing, bank links, Android. Each of these breaks a promise 1.0 makes ([CON-002](../srs/SRS.md#con-002)), so each needs the owner's decision first.

English, or any other second language: 1.0 is in Turkish only ([ADR-0122](../architecture/adr/0122-turkish-only.md)).

## Backlinks
<!-- backlinks:start -->
- [Contributing](../../CONTRIBUTING.md)
- [Documentation map](../README.md)
- [The night build, plan](../implementations/2026-12-30-night-plan.md)
- [Requirements traceability (generated)](../testing/TRACEABILITY.md)
<!-- backlinks:end -->
