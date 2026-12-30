---
id: IMPL-2026-12-30-forms-settings-lock
title: Forms, settings, restore, the lock and the states
status: in-progress
date: 2026-12-30
owner: Mert Efe Şensoy
related: [SCREEN-FORMS, SCREEN-SETTINGS, SCREEN-STATES, SRS]
---

# 2026-12-30: Forms, settings, restore, the lock and the states

**Status:** In progress
**Branch:** `agent/forms`

---

## 1. Problem / Motivation

The demo's forms read a number without showing what they understood, report every mistake in an alert, ask before each deletion and can't undo it. Its settings restore a backup without a preview. It has no lock, no cover in the app switcher and one alert for every storage problem.

In the morning three reviewers who built none of it read the code and looked at the pictures: against Apple's guidelines, against general design rules, and with extreme data. What they found here is in [section 3](#after-the-reviews).

Requirements: [FR-NUM-002](../srs/SRS.md#fr-num-002) to 004, [FR-TRX-001](../srs/SRS.md#fr-trx-001), 005 and 006, [FR-AST-002](../srs/SRS.md#fr-ast-002) to 004, [FR-STO-003](../srs/SRS.md#fr-sto-003) and 004, [FR-BAK-001](../srs/SRS.md#fr-bak-001) to 004, [FR-SEC-001](../srs/SRS.md#fr-sec-001) and 002, [FR-LAK-005](../srs/SRS.md#fr-lak-005).

## 2. What Changed

| File | Change |
|------|--------|
| `App/Forms/FormSheet.swift` | Opens the form for a `FormRoute` and keeps what it was opened with |
| `App/Forms/FormField.swift` | The places in a form that can be wrong, the messages, and `Reading`: what stands under a number |
| `App/Forms/FormPage.swift` | The frame of every form: "Vazgeç", "Kaydet", the first wrong field, a failed write; and the row that deletes |
| `App/Forms/PullDown.swift` | Tells a form that somebody pulled it down while it holds changes |
| `App/Forms/FormRows.swift` | The rows: number, text, day, and their layout at accessibility sizes |
| `App/Forms/TransactionDraft.swift`, `TransactionForm.swift` | "Yeni kayıt" and "Kaydı düzenle" |
| `App/Forms/AmountField.swift`, `CategoryChips.swift`, `CategoryPage.swift` | The large amount, the chips, the list of all categories |
| `App/Forms/AssetForm.swift`, `PurchaseForm.swift`, `PricesForm.swift`, `DebtForm.swift`, `GoalForm.swift` | The other forms, each with its draft |
| `App/Settings/SettingsScreen.swift` | "Ayarlar" |
| `App/Settings/PrivacyPolicy.swift` | The privacy policy as a page, and the one constant for a support address |
| `App/Restore/RestoreSummary.swift`, `RestoreSheet.swift` | What a restore would do, as lines and as a sheet, and picking the file |
| `App/Lock/AppLock.swift`, `LockGate.swift`, `DeviceOwner.swift` | The rules of the lock, its window, and the question to iOS |
| `App/Reminders/Reminders.swift`, `App/Model/DeviceSettings.swift`, `App/SipApp.swift` | Whether iOS lets reminders through, read at each return; `ReminderDelegate` shows them while the app is open and opens Borç on a tap |
| `App/States/LoadProblemScreen.swift`, `SaveProblemAlert.swift`, `Undo.swift` | A file that can't be read, a change that can't be saved, the undo bar |
| `App/Model/AppModel.swift` | `SaveProblem` says what was tried: a change, a deletion, an undo, a restore, or starting over. `deletions`: everything that can still be undone |
| `App/RootView.swift` | `.showsUndoBar()` on each tab's screen; goes to `model.askedTab`, where a widget or a reminder leads, also after the lock |
| `App/Placeholders.swift` | Gone: nothing is a stand-in any more |
| `Strings/forms.json`, `settings.json`, `states.json` | The texts |
| `AppTests/FormsTests.swift`, `SettingsTests.swift`, `LockTests.swift`; `UITests/FormsTests.swift`, `SettingsTests.swift`, `LockTests.swift` | Rules without a screen; journeys and pictures |

## 3. Implementation Approach

**Drafts are plain values.** Each form edits a draft, an `Equatable` struct that holds `NumberField`s. "Something would be lost" is `draft != start`. One throwing function turns the draft into a change of the ledger, or names the first field that is wrong and why. The views stay thin, and the rules are tested without a screen.

**One frame.** `formPage(_:hasChanges:startsAt:fields:edit:)` belongs on the `Form` inside a form's `NavigationStack`. It runs `edit` when "Kaydet" is tapped. A problem goes to `FormFocus`, which every row reads: the page scrolls to the field first, because a row off the screen doesn't exist yet, then the row takes the keyboard by itself. A failed write shows its alert here, because the alert over the tabs can't appear above a sheet.

**A form remembers what it was opened with.** `FormSheet` builds the draft once. If it looked its record up again, deleting the record would empty the sheet while it is still closing.

**No figure is calculated here.** The new average is `asset.adding(lot).averageCost`, the instalments paid are `debt.status(today:)`, "Alımlar tek alım olarak birleşir." compares the purchases before and after `applying`.

**The lock is a state machine** that knows nothing of windows or Face ID (`AppLock`). `LockGate` tells it what the scene does and draws the result in a `UIWindow` above alerts, because a view in the app's own window lies under its sheets. The app locks in the background only. A yes that belongs to a question from before the background opens nothing. Until the first unlock the app's content isn't built at all; later it stays, so an open form keeps its text.

**Undo lives in three places.** `AppModel` keeps every deletion since the app opened. `showsUndoAndSaveProblems()` around the tabs owns the ten seconds of the bar, the announcement and the `UndoManager`; `showsUndoBar()` draws the bar inside each tab, where the safe area ends above the tab bar.

<a id="after-the-reviews"></a>
### After the reviews

Planned before the code, one commit for each group.

1. **Undo.** `AppModel.deletions` is a list; `offeredDeletion` is what the bar shows, and only that has a time. `undoDeletion()` takes the last one, because a deletion remembers its place among the records that were there then. An ordinary change hides the bar and keeps the list, except for a main goal that was typed again: putting the old one back would overwrite it. `registerUndo(with:)` tells the undo manager of the last deletion only and is called again after each round; several registered together would be one group, and one shake would bring back all of them.
2. **Privacy.** A page "Gizlilik politikası" in Ayarlar with the text of `store/legal/privacy-policy.tr.md`, without the sentences that still have a gap for the owner. "Destek" appears in "Hakkında" as soon as one constant holds an address.
3. **Reminders, sheets and the keypad.** The permission is read again whenever the app comes to the front. A tapped reminder opens Borç. Pulling down a changed form asks the question of "Vazgeç". Arrows and "Bitti" stand above the number pad. "Kaydet" and "Yükle" are filled on iOS 26.
4. **Smaller things:** names and notes stop at the length a record keeps and grow over several lines; the restore preview shows the file's name without its ending; the lock says "Kilit açılmadı, yeniden dene." to VoiceOver too, and the plain cover no longer calls itself locked. The rest is under [Not done](#not-done).

**A tap that comes from outside waits in the model.** `askedTab` is set by a widget's link and by a tapped reminder. While the app is locked there is no `RootView` that could hear of it; `RootView` reads it as soon as it is there and sets it back to nil. The notification delegate is set in `SipApp.init`, because iOS hands over the tap that started the app right after the launch.

**Pulling down a changed form.** UIKit tells the sheet's delegate that somebody tried (`presentationControllerDidAttemptToDismiss`), and that delegate is SwiftUI's. `onPullDown` puts its own in front, only while the form holds changes, and hands every call on; without that SwiftUI wouldn't learn that a sheet has closed, and it couldn't open again. If the sheet can't be found, the form behaves as before: it stays open and says nothing. Only the four calls about closing are handed on; whatever else SwiftUI's delegate may answer, such as an adaptive style, is silent while a form holds changes, because handing on everything needs an exception from Swift 6's isolation that nobody could compile here.

**From field to field.** `FormFocus.current` is the field with the keyboard, `move(to:)` asks another one to take it. The page scrolls first, as with a wrong field.

## 4. Mathematical / Statistical Details

- **Size of the amount.** With d and u the widths of the digits at 56 pt and of "TL" at 28 pt (both scaled with the text size), g the gap with room for the cursor, and w the row's width, everything is drawn at the share min(1, max(½, (w − g) / (d + u))).
- **Chips on three rows.** Chips are placed in order, and a new row starts when the next one doesn't fit. A row's width is always the sum of some neighbouring chips and the gaps between them, so the narrowest width that needs at most three rows is the smallest such sum that does. The layout reports it as its ideal width, and `ViewThatFits` drops the least used category until that fits. "Diğer" is never dropped.

## 5. Design Decisions

| Decision | Alternatives considered | Why this one |
|----------|------------------------|--------------|
| The lock opens on a phone without a passcode, [ADR-0080](../architecture/adr/0080-a-phone-without-a-passcode-opens.md) | Staying locked | Nobody is shut out of their own records |
| A price that was emptied is a mistake, an emptied dollar rate isn't | Zero for both | A price of zero makes an asset worth nothing without a word; a missing rate has its own messages |
| Prices that weren't touched aren't checked | Checking all | An old asset without a price would keep everybody from saving the rest |
| Dollar cash keeps its purchase rate while the amount is the same or less | Dropping it | The form doesn't show it for cash, so it must not change silently |
| "Yükle" is off when only settings differ and they are left out | A button that does nothing | It says at once that nothing would happen |
| A file that can't be read for another reason gets a calm page of its own, without "Boş başla" | The damaged-file page | The file may be fine, so nothing should invite to replace it |
| The reading of a number stands inside the field's 44 pt | A line that comes and goes; a line of its own | Nothing jumps while typing, and an empty row has no hole. Found in the first pictures |
| Undo reaches back to the start of the app, [ADR-0023](../architecture/adr/0023-delete-without-asking.md) | One step, gone with the bar | Two wrong swipes, or one noticed late, lost a record for good |
| After "Geri al" the bar offers the deletion before, while its time runs | The bar goes, the rest by shaking | Few people know that a phone can be shaken |
| The policy's text is a copy in the code, and a test compares it with `store/legal` | A link to a published page; the String Catalog; the file as a resource | There is no address yet, and it can be read offline. In the catalog one document would be thirty loose texts. Whether Xcode copies a Markdown file from a synchronized folder can't be tried here |
| "Kaydet" writes `Palette.golUstu` on göl by itself | Leaving the text to iOS | In dark mode göl is light, and white on it can't be read |
| "Yazdıklarımı sil" when typed text is thrown away | "Sil" | "Sil" at the end of the same form deletes the record |
| Names and notes stop at the length a record keeps | Cutting when saving, as before | Nobody saw that something was missing |
| They grow over several lines, and Return only closes the keyboard | One line, as before | 120 characters can't be read in one line. A line break has no place in a row of a list |
| Arrows only in forms with more than one field to type in | In all | "Yeni kayıt" goes on with a chip, and the bar would cover chips on the small iPhone |
| What was tried decides the alert's words: a change, a deletion, an undo, a restore, "Boş başla" | One text for every failed write | Only somebody who typed something can keep what they typed |
| Saving a record gives no haptic | `.success`, as the brief first said | The one that celebrates belongs to the drop, and this one would also play for spending |

## 6. Verification

- [ ] `AppTests/FormsTests.swift`, `SettingsTests.swift`, `LockTests.swift` on CI
- [ ] `UITests/FormsTests.swift`, `SettingsTests.swift`, `LockTests.swift` on CI
- [ ] Pictures looked at: every form, settings, restore, lock and states, normal and largest text, dark
- [ ] **On an iPhone:** Face ID, the passcode after it, turning the lock on and off, and removing the passcode while it is on
- [ ] **On an iPhone:** the app switcher shows only the cover, also over an open form and with the keyboard up
- [ ] On CI, new after the reviews: `ReminderDelegateTests`, `PrivacyPolicyTests`, `FormTextTests`, `theArrowsGoFromFieldToField`, the undo tests in `ModelTests.swift`; `testTheArrowsLeadThroughAForm`, `testPullingDownAChangedFormAsks`, `testThePrivacyPolicyIsInTheApp`
- [ ] Pictures: the text on the filled "Kaydet" in dark mode; a form with a long name
- [ ] **On an iPhone:** a reminder that comes while the app is open, a tap on one while it is closed and while it is locked, and Ayarlar after the notifications were turned off in iOS
- [ ] **On an iPhone:** the locked-phone page right after a restart; saving a backup to Files and opening it again; shaking to undo

<a id="not-done"></a>
### Not done

Findings of the reviews that wait for a later version. The code for them is written and never compiled, in commits 69982fc and c6528e4 on the branch `agent/forms`.

- Restore preview: a sentence that a restore can't be undone, and how many other fields of a record differ.
- Ayarlar: the names of the three rows that open a form in the colour of a button.
- A new debt starts today, and today counts as paid; it should start on the same day next month.
- Shorter form titles; "Varlığı düzenle", "Borcu düzenle", "Fiyatları güncelle" and "Varlık başına hedef" are cut at the largest text.
- Categories: a row that adds the searched word, "Ara" instead of iOS's "Arayın", and "Yeni kategori" below the lists.
- Chips: one very long category of the person's own leaves room for three chips instead of six.
- "Yeni kayıt" at the largest text: the empty line under the amount pushes the categories down.
- A widget or a reminder that is tapped while a sheet is open changes the tab behind the sheet.

## 7. Related Docs

- [Forms](../design/screens/forms.md)
- [Settings, restore, lock](../design/screens/settings-restore-lock.md)
- [States](../design/screens/states.md)
