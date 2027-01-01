# Store pack

Everything for the App Store page. **To submit the app, follow [SUBMIT.md](SUBMIT.md)**: every field of App Store Connect with the text to paste. Nothing here has been sent to Apple.

| Where | What | Kept right by |
|---|---|---|
| [SUBMIT.md](SUBMIT.md) | The owner's sheet | `scripts/store/check.mjs`: its texts are the ones in the files below |
| `metadata/tr` | Name, subtitle, keywords, promotional text, description, in the folder name that App Store Connect tools read | `scripts/store/check.mjs`: lengths, the owner's own words, Turkish only, forbidden claims |
| `legal/` | Privacy policy and support page | `scripts/store/check.mjs --final`, and a test that compares the policy with the app's |
| `pages/` | The same two as web pages, exactly what the branch `gh-pages` serves: [Gizlilik](https://mertefesensoy.github.io/butcem-evde/gizlilik/), [Destek](https://mertefesensoy.github.io/butcem-evde/destek/). After a change, push this folder to that branch again | `scripts/store/pages/build.mjs` |
| [review-notes.md](review-notes.md) | What App Review should know, and what to do if it refuses | `scripts/store/check.mjs` |
| `screenshots/` | Six pictures in two sizes, cropped from one drawing | `scripts/store/art/build.mjs` |
| `art/`, `captures/`, `numbers.json` | That drawing, the app's screens in it, and every number a person can read in them | the same, and MoneyCore's `StorePictureTests` |

## The pictures

"Evin içi", the owner's choice of three drafts: a house cut open, one room per picture, and every screen is a thing in its room. The screens are captures of the iPhone 17 Pro Max simulator with iOS 26.5 and the sample data, placed in a VectorCraft drawing. Nothing inside a screen was retouched; some are cropped. Levels outside the screens are true as well: the jars hold 4/9, 2/6 and 11/24, the bowl in the kitchen 36.6%.

To change them, edit [rooms.mjs](../scripts/store/art/rooms.mjs) and run `node scripts/store/art/build.mjs --write` on Windows with VectorCraft. `--rebuild` draws them twice and compares the bytes.

## Decided by the owner (1 January 2027)

Free; all countries; published by Mert Efe Şensoy; the support address; the pages on GitHub Pages of this repository; the concept of the pictures, and later the same day all six pictures as the final set and the publishing of both pages. The name and subtitle are the owner's words ([ADR-0120](../docs/architecture/adr/0120-name-butcem-evde.md)), and the app is in Turkish only ([ADR-0122](../docs/architecture/adr/0122-turkish-only.md)).

The category (Finance), the age rating (4+) and "Data Not Collected" are proposals with their reasons in the sheet. The privacy policy describes what the code does; it isn't legal advice.
