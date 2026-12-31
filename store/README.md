# Store pack

Drafts for the App Store page. **Nothing here has been sent to Apple or published.**

| Where | What |
|---|---|
| `metadata/tr` | Name, subtitle, keywords, promotional text, description, in the folder name that App Store Connect tools read |
| `legal/` | Privacy policy and support page |
| `review-notes.md` | What App Review should know, and what to do if it refuses |
| `screenshots/` | Six 6.9-inch pictures (1320 × 2868) with the sample data, compressed without losing a pixel and without an alpha channel, from the iPhone 17 Pro Max simulator with iOS 26.5 (code `86a9478`, see the [night log](../docs/status/NIGHT-LOG.md) at 21:58 on 31 December). Nothing was added or retouched |

`node scripts/store/check.mjs` checks lengths, the name and subtitle, that every text is Turkish, and forbidden claims. Before submitting, run it with `--final`: it then also fails on every [PLACEHOLDER].

## The rest of the page

| Field | Proposed | Why |
|---|---|---|
| Category | Finance | That is where people look for it; hiding it elsewhere would look like avoiding the rules |
| Age rating | 4+ | Nothing in the questionnaire applies |
| App privacy | "Data Not Collected" | The app makes no network calls, and CI checks that |
| Encryption | None beyond the system's | `ITSAppUsesNonExemptEncryption` is `NO` |
| Price | The owner's decision | |
| Name and subtitle | "Bütçem Evde", "Gelir, gider, yatırım, hedef" | The owner's words ([ADR-0120](../docs/architecture/adr/0120-name-butcem-evde.md)). Whether the name is free is only known in App Store Connect |
| Language | Turkish only | [ADR-0122](../docs/architecture/adr/0122-turkish-only.md) |
| Storefronts | All of them is my recommendation; the owner decides | A Turkish app is useful to Turks abroad too |

## The owner still has to

1. Put a support address and a date into the two texts in `legal/`, and publish them somewhere with a web address. Use an address meant for the public.
2. Decide who publishes the app: [ADR-0110](../docs/architecture/adr/0110-a-notebook-not-a-financial-service.md).
3. Have somebody read the privacy policy. It describes what the code does; it isn't legal advice.
