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
| Aylar | `ScenePage`: the washing line, "Henüz kayıt yok", "Bir gelir ya da gider yazınca ayların burada görünür.", "Kayıt ekle" |
| Yatırım, Borç | [Yatırım](yatirim.md#empty), [Borç](borc.md#empty) |
| Hedef | [Hedef](hedef.md#no-goal-yet) |

The drawings are [scenes](../README.md#symbols-and-scenes). Only Özet offers the sample. In a `ScenePage` the description is `.quiet()` and the button a `FilledButton`. The toolbar stays.

## Sample
First on Özet, Aylar, Yatırım and Borç: one quiet line without a card, "Örnek veriler, kaydedilmez" and the button "Kapat" (VoiceOver: "Örneği kapat"). On the goal lake it is one line, "Örnek veriler" with "Kapat" ([Hedef](hedef.md#states)). Everything can be tried; nothing is written, to the file or to the widgets. Closing it brings the person's own records back at once.

## Damaged file
Replaces the whole app, tabs included.
- `ScenePage`: the broken jetty, **"Kayıtların okunamadı"**, "Dosya bozulmuş görünüyor. Olduğu gibi duruyor, üzerine bir şey yazılmadı."
- `FilledButton` "Yeniden dene", then as text buttons "Yedek yükle", "Dosyayı paylaş" (`ShareLink` with the file as it is) and "Boş başla". When it fails again: "Dosya hâlâ okunamıyor." under the first button, also announced.
- "Yedek yükle" and "Boş başla" first move the damaged file aside; they never delete it. "Boş başla" asks: "Yeni bir dosyayla başlansın mı?", "Okunamayan dosya silinmez, telefonunda kalır."

## A file from a newer version
The same screen without "Boş başla" and "Yedek yükle" (`StorageProblem.newerVersion`): the bottle with a letter, **"Uygulamayı güncelle"**, "Kayıtların, uygulamanın daha yeni bir sürümüyle yazılmış. Olduğu gibi duruyorlar." Buttons "Yeniden dene" and "Dosyayı paylaş".

## Repaired fields
The file opened, but some fields couldn't be read (`Loaded.repairs`). An alert, once: **"Bazı alanlar okunamadı"**, "2 alan okunamadı; yerine sıfır, boş ya da bugünün tarihi yazılmış olabilir. Kayıtlarını kontrol et. Dosyanın eski hâli telefonunda duruyor.", "Tamam".

## Phone locked
iOS keeps the file closed while the phone is locked. It can only be seen for a moment.
- `ScenePage`: the shut house, "Telefon kilitli", "Kilidi açınca kayıtların görünür." No button: it loads by itself when iOS says the file is available, and again when the app becomes active.
- Never the damaged-file screen, and no change can be made meanwhile.

## Disk full
An alert over the form: **"Kaydedilmedi"**, "Telefonunda yer kalmamış. Biraz yer açıp yeniden kaydet; yazdıkların burada duruyor.", "Tamam". The form keeps everything, the list still shows the last saved state.

What was tried decides the words, because only somebody who typed something can keep it:
- Any other write problem: "Kaydedilmedi", "Dosyaya yazılamadı. Yazdıkların burada duruyor; yeniden dene."
- A deletion, also of everything: **"Silinemedi"**, "Kayıtların olduğu gibi duruyor. Yeniden dene; olmazsa telefonunda biraz yer aç." After a swipe the row comes back.
- A restore: [its own text](settings-restore-lock.md#restore).
- An undo: **"Geri alınamadı"**, with the text of a deletion. The bar is there again.
- "Boş başla" beside a damaged file: **"Yeni dosya açılamadı"**, "Okunamayan dosya olduğu gibi duruyor. Yeniden dene; olmazsa telefonunu yeniden başlat."

## Deleting
Every deletion asks first, from a swipe, a long press and a form ([ADR-0025](../../architecture/adr/0025-ask-before-deleting.md)). iOS's `confirmationDialog` on what was tapped.

| What | Title | Below it | Button |
|---|---|---|---|
| A record | "Market kaydı silinsin mi?" | "15 Aralık 2026, 11.700,00 TL." | "Kaydı sil" |
| An asset | its name and "silinsin mi?" | "Yazdığın 3 alım da silinir." when there are several | "Varlığı sil" |
| "Birikim", filled by "Para ekle" | the same | "5.000 TL hedef hesabından çıkar." | "Eldeki paraya ekle ve sil", then "Yalnızca varlığı sil" |
| A debt | the same | "12 taksitlik plan silinir." | "Borcu sil" |
| A goal | the same | | "Hedefi sil" |

All of them end with "Sildikten hemen sonra geri alabilirsin." and then the undo bar comes. An asset whose purchases become one asks at "Kaydet": "Alımlar birleştirilsin mi?", "Yazdığın alımların yerine tek bir alım geçer. Bu geri alınamaz.", "Birleştir ve kaydet".

## Copying
A small `doc.on.doc` in `gol` beside the main figure of Özet, a month, Yatırım and Borç; on the lake it has the lake's two inks. It becomes a checkmark for two seconds, the phone taps back, and VoiceOver hears "Kopyalandı". In the long-press menu of a row "Kopyala" takes the row as one line, "15 Aralık 2026, Market, 11.700,00 TL"; there "Kopyalandı" stands where the undo bar would be, unless that is there. It stays on the iPhone for ten minutes ([ADR-0026](../../architecture/adr/0026-what-is-copied-stays-and-expires.md)).

## Waiting
The records are one file on the phone, so nearly always nobody waits. After 200 ms without them the page shows its own layout in `systemFill`: the card, then rows of a circle and two bars. It goes the moment the records are there; there is no shortest time. It breathes between 100% and 50% in 900 ms each way, not at all with Reduce Motion, and VoiceOver hears "Kayıtların açılıyor" or "Yedek okunuyor". No water in it: a height would say an amount.

## Undo
After any deletion and after money went into a goal, on every tab: a bar above the tab bar.
- "**Market kaydı** **silindi**" and "Geri al". A record is its category and "kaydı"; an asset, a debt or a goal is its name alone, and without a name its kind or "Hedef". Two texts on one line: a long name is cut with "…", "silindi" never.
- `safeAreaInset(edge: .bottom)` on each page's own list, so it can still scroll clear of the bar; around the `NavigationStack` the inset doesn't reach the list. Background `secondarySystemGroupedBackground`, corner radius 14, a hairline in `separator`, 16 pt from the sides, at least 50 pt tall. "Geri al" in `gol`, semibold, 44 pt. No glass, no countdown.
- **Only the bar has a time:** 10 seconds, or until the next change. With VoiceOver or Switch Control on it stays until the next change.
- **Every deletion since the app opened can be undone,** the last one first, by shaking the phone or with the three-finger swipe (`UndoManager`), also when the bar is gone and after other changes. After "Geri al" the bar offers the deletion before, if its bar would still be there: two wrong swipes take two taps.
- **Money added to a goal:** "**5.000 TL** **eklendi**", from the moment the drop lands. Taking it back restores all records as they were, so any other saved change ends the offer, for the shake too. VoiceOver hears "%44,5. Biriken 400.300 lira. Geri alabilirsin." instead of a second announcement.
- **After a record of the kind Yatırım,** a new one or one that was of another kind before ([FR-CSH-005](../../srs/SRS.md#fr-csh-005)): "**10.000 TL**" over "eldeki parandan çıktı", and "Varlık ekle", which opens the asset form with the kind of the category. The words stand in two lines, because beside the button they don't fit in one. Same ten seconds, gone at the next change, never for a record dated ahead and never while money in hand isn't counted. It asks nothing and blocks nothing, so it isn't an alert. VoiceOver: "10.000 lira eldeki parandan çıktı. Aldığın varlığı ekleyebilirsin."
- The list is emptied after a restore, after "Hepsini sil", and when the sample opens or closes. A main goal that was removed can't come back once a new one is typed, because it would overwrite it.
- "Geri al" puts the record back in its place and shows it. VoiceOver hears "Market kaydı silindi. Geri alabilirsin." and then "Geri alındı."
- **Largest text:** the name on one line, which shrinks a little before it is cut, "silindi" under it, then the button.
- It fades in 200 ms; with Reduce Motion the same.

## Not here
No loading spinner, no "bir şeyler ters gitti", no e-mail address to write to, no toast for things that went well, except that something was copied.

## Texts

| Türkçe |
|---|
| Henüz kayıt yok |
| Bir gelir ya da gider yazınca ayların burada görünür. |
| Örnek veriler, kaydedilmez |
| Kayıtların okunamadı |
| Dosya bozulmuş görünüyor. Olduğu gibi duruyor, üzerine bir şey yazılmadı. |
| Dosyayı paylaş |
| Boş başla |
| Yeni bir dosyayla başlansın mı? |
| Okunamayan dosya silinmez, telefonunda kalır. |
| Uygulamayı güncelle |
| Kayıtların, uygulamanın daha yeni bir sürümüyle yazılmış. Olduğu gibi duruyorlar. |
| Bazı alanlar okunamadı |
| %lld alan okunamadı; yerine sıfır, boş ya da bugünün tarihi yazılmış olabilir. Kayıtlarını kontrol et. Dosyanın eski hâli telefonunda duruyor. |
| Telefon kilitli |
| Kilidi açınca kayıtların görünür. |
| Telefonunda yer kalmamış. Biraz yer açıp yeniden kaydet; yazdıkların burada duruyor. |
| Silinemedi |
| Geri alınamadı |
| Yeni dosya açılamadı |
| Okunamayan dosya olduğu gibi duruyor. Yeniden dene; olmazsa telefonunu yeniden başlat. |
| Dosya hâlâ okunamıyor. |
| Kayıtların olduğu gibi duruyor. Yeniden dene; olmazsa telefonunda biraz yer aç. |
| Dosyaya yazılamadı. Yazdıkların burada duruyor; yeniden dene. |
| %@ kaydı |
| %@ silindi |
| silindi |
| Hedef |
| %@ silindi. Geri alabilirsin. |
| %@ eklendi |
| Geri alındı. |

## Backlinks
<!-- backlinks:start -->
- [Design, the rules every screen shares](../README.md)
- [Aylar, the months](aylar.md)
- [Borç, instalments and loans](borc.md)
- [Forms, new record to goal](forms.md)
- [Hedef, the goal lake](hedef.md)
- [Özet, the summary](ozet.md)
- [Settings, backup, restore and the lock](settings-restore-lock.md)
- [Yatırım, the investments](yatirim.md)
- [Colours, the contrast check, shared parts and the screen briefs](../../implementations/2026-12-30-design-foundations.md)
- [Forms, settings, restore, the lock and the states](../../implementations/2026-12-30-forms-settings-lock.md)
- [MoneyCore, the rules without an interface](../../implementations/2026-12-30-moneycore.md)
- [2026-12-31 — An amount just added to a goal can be taken back](../../implementations/2026-12-31-take-money-back.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
