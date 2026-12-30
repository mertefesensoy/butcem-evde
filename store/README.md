# Store pack

Drafts for the App Store page. **Nothing here has been sent to Apple or published.**

| Where | What |
|---|---|
| `metadata/tr`, `metadata/en-US` | Name, subtitle, keywords, promotional text, description, in the folder names that App Store Connect tools read |
| `legal/` | Privacy policy and support page, Turkish and English |
| `review-notes.md` | What App Review should know, and what to do if it refuses |
| `screenshots/` | 6.9-inch pictures, straight from the simulator |

`node scripts/store/check.mjs` checks lengths, both languages and forbidden claims. Before submitting, run it with `--final`: it then also fails on every [PLACEHOLDER].

## The rest of the page

| Field | Proposed | Why |
|---|---|---|
| Category | Finance | That is where people look for it; hiding it elsewhere would look like avoiding the rules |
| Age rating | 4+ | Nothing in the questionnaire applies |
| App privacy | "Data Not Collected" | The app makes no network calls, and CI checks that |
| Encryption | None beyond the system's | `ITSAppUsesNonExemptEncryption` is `NO` |
| Price | The owner's decision | |
| Name | "Şıp: Bütçe ve Birikim" | Whether it is free is only known in App Store Connect |

## The owner still has to

1. Put a support address and a date into the four texts in `legal/`, and publish them somewhere with a web address. Use an address meant for the public.
2. Decide who publishes the app: [ADR-0110](../docs/architecture/adr/0110-a-notebook-not-a-financial-service.md).
3. Have somebody read the privacy policy. It describes what the code does; it isn't legal advice.
