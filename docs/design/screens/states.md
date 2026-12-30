---
id: SCREEN-STATES
title: Empty, sample, problems and undo
status: draft
date: 2026-12-30
owner: Mert Efe Şensoy
related: [DESIGN-RULES, SRS]
---

# States

[Shared rules](../README.md) · [FR-STO-001](../../srs/SRS.md#fr-sto-001) to [004](../../srs/SRS.md#fr-sto-004)

**The rule for all of them:** say what happened, say what is safe, offer the one thing to do. No codes, no blame, no red screen.

## Empty

| Where | Shows |
|---|---|
| Özet | "Buradan başla" with three buttons, then the sample ([Özet](ozet.md#empty-ledger)) |
| Aylar | `ContentUnavailableView`: `calendar`, "Henüz kayıt yok", "Bir gelir ya da gider yazınca ayların burada görünür.", "Kayıt ekle" |
| Yatırım, Borç | [Yatırım](yatirim.md#empty), [Borç](borc.md#empty) |
| Hedef | [Hedef](hedef.md#no-goal-yet) |

Only Özet offers the sample. In a `ContentUnavailableView` the description is `.quiet()` and the button a `FilledButton`. The toolbar stays.

## Sample
First section on Özet, Aylar, Yatırım and Borç: "Örnek verilere bakıyorsun. Değişiklikler kaydedilmez." and the button "Örneği kapat". On the goal lake it is one line, "Örnek veriler" with "Kapat" ([Hedef](hedef.md#states)). Everything can be tried; nothing is written, to the file or to the widgets. Closing it brings the person's own records back at once.

## Damaged file
Replaces the whole app, tabs included.
- `ContentUnavailableView`: symbol `doc.badge.ellipsis`, **"Kayıtların okunamadı"**, "Dosya bozulmuş görünüyor. Olduğu gibi duruyor, üzerine bir şey yazılmadı."
- `FilledButton` "Yeniden dene", then as text buttons "Yedek yükle", "Dosyayı paylaş" (`ShareLink` with the file as it is) and "Boş başla".
- "Yedek yükle" and "Boş başla" first move the damaged file aside; they never delete it. "Boş başla" asks: "Yeni bir dosyayla başlansın mı?", "Okunamayan dosya silinmez, telefonunda kalır."

## A file from a newer version
The same screen without "Boş başla" and "Yedek yükle" (`StorageProblem.newerVersion`): symbol `arrow.down.app`, **"Uygulamayı güncelle"**, "Kayıtların, uygulamanın daha yeni bir sürümüyle yazılmış. Olduğu gibi duruyorlar." Buttons "Yeniden dene" and "Dosyayı paylaş".

## Repaired fields
The file opened, but some fields couldn't be read (`Loaded.repairs`). An alert, once: **"Bazı alanlar okunamadı"**, "2 alan okunamadı ve güvenli bir değerle dolduruldu. Dosyanın eski hâli telefonunda duruyor.", "Tamam".

## Phone locked
iOS keeps the file closed while the phone is locked. It can only be seen for a moment.
- `ContentUnavailableView`: `lock`, "Telefon kilitli", "Kilidi açınca kayıtların görünür." No button: it loads by itself when iOS says the file is available, and again when the app becomes active.
- Never the damaged-file screen, and no change can be made meanwhile.

## Disk full
An alert over the form: **"Kaydedilmedi"**, "Telefonunda yer kalmamış. Biraz yer açıp yeniden kaydet; yazdıkların burada duruyor.", "Tamam". The form keeps everything, the list still shows the last saved state. After a swipe to delete the row comes back, with the same alert and "Kayıt silinmedi, olduğu gibi duruyor." as its message.
Any other write problem: "Dosyaya yazılamadı. Yazdıkların burada duruyor; yeniden dene."

## Undo
After any deletion, on every tab: a bar above the tab bar.
- "**Market silindi**" and "Geri al". The name is the record's category, or the asset's, debt's or goal's name.
- `safeAreaInset(edge: .bottom)`, so the list can still scroll clear of it. Background `secondarySystemGroupedBackground`, corner radius 14, a hairline in `separator`, 16 pt from the sides, at least 50 pt tall. "Geri al" in `gol`, semibold, 44 pt. No glass, no countdown.
- It stays 10 seconds, or until the next change. With VoiceOver or Switch Control on it stays until the next change.
- One step. The deletion is also registered with the `UndoManager`, so shaking the phone and the three-finger swipe work.
- "Geri al" puts the record back in its place and shows it. VoiceOver hears "Market silindi. Geri alabilirsin." and then "Geri alındı."
- **Largest text:** two lines, the button under the text.
- It fades in 200 ms; with Reduce Motion the same.

## Not here
No loading spinner (a local file opens at once), no "bir şeyler ters gitti", no illustration, no e-mail address to write to, no toast for things that went well.

## Texts

| Türkçe | English |
|---|---|
| Henüz kayıt yok | No records yet |
| Bir gelir ya da gider yazınca ayların burada görünür. | Your months appear here once you enter an income or a spending. |
| Örnek verilere bakıyorsun. Değişiklikler kaydedilmez. | You're looking at sample data. Changes aren't saved. |
| Kayıtların okunamadı | Your records couldn't be read |
| Dosya bozulmuş görünüyor. Olduğu gibi duruyor, üzerine bir şey yazılmadı. | The file seems damaged. It is still there as it was; nothing was written over it. |
| Dosyayı paylaş | Share the file |
| Boş başla | Start empty |
| Yeni bir dosyayla başlansın mı? | Start with a new file? |
| Okunamayan dosya silinmez, telefonunda kalır. | The unreadable file isn't deleted; it stays on your phone. |
| Uygulamayı güncelle | Update the app |
| Kayıtların, uygulamanın daha yeni bir sürümüyle yazılmış. Olduğu gibi duruyorlar. | Your records were written by a newer version of the app. They are still there as they were. |
| Bazı alanlar okunamadı | Some fields couldn't be read |
| %lld alan okunamadı ve güvenli bir değerle dolduruldu. Dosyanın eski hâli telefonunda duruyor. | one: %lld field couldn't be read and was given a safe value. The file as it was is kept on your phone. / other: %lld fields couldn't be read and were given safe values. The file as it was is kept on your phone. |
| Telefon kilitli | The phone is locked |
| Kilidi açınca kayıtların görünür. | Your records appear when you unlock it. |
| Telefonunda yer kalmamış. Biraz yer açıp yeniden kaydet; yazdıkların burada duruyor. | Your phone is out of space. Free some up and save again; what you typed is still here. |
| Kayıt silinmedi, olduğu gibi duruyor. | The record wasn't deleted; it is still there. |
| Dosyaya yazılamadı. Yazdıkların burada duruyor; yeniden dene. | The file couldn't be written. What you typed is still here; try again. |
| %@ silindi | %@ deleted |
| %@ silindi. Geri alabilirsin. | %@ deleted. You can undo this. |
| Geri alındı. | Undone. |

## Backlinks
<!-- backlinks:start -->
- [Design, the rules every screen shares](../README.md)
- [Aylar, the months](aylar.md)
- [Borç, instalments and loans](borc.md)
- [Forms, new record to goal](forms.md)
- [Hedef, the goal lake](hedef.md)
- [Settings, backup, restore and the lock](settings-restore-lock.md)
- [Yatırım, the investments](yatirim.md)
- [Colours, the contrast check, shared parts and the screen briefs](../../implementations/2026-12-30-design-foundations.md)
- [Forms, settings, restore, the lock and the states](../../implementations/2026-12-30-forms-settings-lock.md)
- [MoneyCore, the rules without an interface](../../implementations/2026-12-30-moneycore.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
