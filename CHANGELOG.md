# Changelog

All notable changes to Bütçem Evde, newest first. The format follows [Keep a Changelog](https://keepachangelog.com/).

## Unreleased

The first version: the original budget demo rebuilt as Bütçem Evde.

- The name is Bütçem Evde, the app icon is the lake with a ₺ wallet in front, and the app is in Turkish only ([ADR-0120](docs/architecture/adr/0120-name-butcem-evde.md), [ADR-0121](docs/architecture/adr/0121-lake-and-wallet-icon.md), [ADR-0122](docs/architecture/adr/0122-turkish-only.md)).

### Added
- **Eldeki para:** income reaches net worth. Money in hand is a starting amount plus income and investment sales, minus spending and investment records up to today. A tap on Özet sets it to what the person has now; older files and backups keep their net worth until the person chooses ([ADR-0019](docs/architecture/adr/0019-money-in-hand.md)).
- "Para ekle" on the main goal takes the money from Eldeki para, so net worth stays the same. Whoever later lowers or deletes it can give it back, and restoring a backup neither makes nor loses it. After an investment record a bar offers to add the asset.
- Forms open with their keypad on iOS 26 too. Sometimes it was missing until the field was tapped.
- Özet, Aylar, Yatırım, Hedef and Borç in a new design for light and dark, up to the largest text size.
- Hedef is a lake whose water stands at the real percentage. Money put into the goal falls as one drop, with a sound and a tap in the hand. Özet shows net worth as water; plans, savings rate and further goals are small bowls.
- New records take an amount, a category chip and "Kaydet"; the form shows how it read the number while you type.
- A new record, purchase or instalment plan can be dated at most one year ahead. Records that are already there keep their date ([FR-CAL-003](docs/srs/SRS.md#fr-cal-003)).
- A Face ID lock, off by default, and a cover in the app switcher.
- The app asks before it deletes or replaces something, by name, and undo still brings a deletion back ([ADR-0025](docs/architecture/adr/0025-ask-before-deleting.md)).
- Amounts and records can be copied; a copy stays on this iPhone and expires after ten minutes ([ADR-0026](docs/architecture/adr/0026-what-is-copied-stays-and-expires.md)).
- Symbols of its own for every category and kind of asset, drawings on the pages that have nothing to show, and a far bank and depth for the lake on Özet and in its widget.
- "Tablo olarak kaydet" in Ayarlar: the records as a CSV file for Numbers or Excel.
- A tap on a reminder opens Borç, and a tap on a widget its tab, also while the app is locked.
- A search over all records on Aylar: category, note, date and amount.
- A skeleton of the page when reading takes long enough to notice.
- Arrows and "Bitti" above the keyboard in the longer forms, and stronger colours with Increase Contrast.
- An amount just added to a goal can be taken back, and "Para ekle" asks before it drops a typed amount.
- On iOS 26 the tab bar is always dark over the lake on Hedef, so that the name of the tab can be read.
- Every release opens the files of all earlier ones: each leaves a sample file behind, and CI opens them all ([ADR-0029](docs/architecture/adr/0029-every-release-opens-older-files.md)).
- A preview before a backup is restored, and clear texts when a file can't be read or the phone is full.
- Widgets for the goal, net worth and the next instalments; "Kayıt ekle" for Siri and Shortcuts; instalment reminders without amounts.

- The privacy policy names its publisher and date, and Ayarlar has the row "Destek", which opens the Mail app.

### Fixed, compared with the demo
- A dollar asset's cost uses the rate of its purchase day. Without that rate the app says "kur bilgisi yok" and never guesses ([ADR-0014](docs/architecture/adr/0014-purchases-keep-their-rate.md)).
- "12.345" is read by the keypad's own separator, or the app asks which number is meant ([ADR-0013](docs/architecture/adr/0013-reading-typed-numbers.md)).
- Amounts are exact decimals ([ADR-0011](docs/architecture/adr/0011-exact-numbers-and-our-own-json.md)).
- The Turkish words in a backup are separate from the labels on the screen; backups of the demo and the web version still open ([ADR-0015](docs/architecture/adr/0015-backup-and-restore.md)).
- The data file can't be read while the phone is locked, and is never overwritten unless it was read ([ADR-0016](docs/architecture/adr/0016-the-ledger-file.md)).
