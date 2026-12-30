---
id: SCREEN-SETTINGS
title: Settings, backup, restore and the lock
status: draft
date: 2026-12-30
owner: Mert Efe Şensoy
related: [DESIGN-RULES, SRS]
---

# Settings, restore, lock

[Shared rules](../README.md) · [FR-BAK-002](../../srs/SRS.md#fr-bak-002) · [FR-BAK-004](../../srs/SRS.md#fr-bak-004) · [FR-SEC-001](../../srs/SRS.md#fr-sec-001) · [FR-SEC-002](../../srs/SRS.md#fr-sec-002) · [FR-LAK-005](../../srs/SRS.md#fr-lak-005) · [FR-NTF-001](../../srs/SRS.md#fr-ntf-001)

## Ayarlar
A sheet from every tab: `Form`, inline title, "Bitti" trailing. Changes apply at once.

1. **"Hedefler ve kur":** Birikim hedefi **900.000 TL** · Varlık başına hedef **100.000 TL** · Dolar kuru **40,00 TL**. Each opens its [form](forms.md); the value is "Yok" when empty.
2. **"Ses":** toggle "Damla sesi", on. Footer "Hedefine para eklediğinde çalar. Sessiz modda çalmaz."
3. **"Kilit":** toggle "Face ID ile aç", off. Footer "Açılışta Face ID sorulur; olmazsa telefonunun parolası. Bu ayar açıkken araç takımlarında tutar görünmez." On a phone with Touch ID the word is Touch ID, without either it is "Parola ile aç".
4. **"Hatırlatmalar"** (wave 4): toggle "Taksit hatırlatmaları", off; when on, a `Picker` "Ne zaman": "Aynı gün", "1 gün önce", "3 gün önce". Footer "Bildirimde tutar yazmaz." Permission is asked when the toggle is turned on. Refused in iOS: the toggle goes back off, with "Bildirimlere iOS ayarlarından izin ver." and the button "iOS ayarlarını aç".
5. **"Yedek":** "Yedek al" (`square.and.arrow.up`) and "Yedek yükle" (`square.and.arrow.down`). Footer "Yedek, bütün kayıtlarını içeren okunabilir bir dosyadır. Web uygulamasından aldığın yedek de açılır."
6. **"Örnek veriler":** "Örnek verilerle gez" or "Örneği kapat". Footer as in [texts](../texts.md#sample-ledger).
7. **"Gizlilik",** text only: "Kayıtların bu telefonda durur ve hiçbir sunucuya gönderilmez. Telefonunun iCloud yedeği açıksa o yedeğin içindedir."
8. **"Bütün verilerimi sil",** red. Not shown with the sample.
9. **"Hakkında":** Sürüm 1.0 (1).

- **Yedek al** opens the system's `fileExporter`. File name `Şıp yedek 2026-12-30.json`. After saving, a line under the button: "Yedek kaydedildi." Cancelling says nothing. If it fails, an alert "Yedek kaydedilemedi" with iOS's reason.
- **Deleting everything** asks: "Bütün verilerin silinsin mi?", "Bu geri alınamaz. Yedeğin yoksa önce yedek al.", "Hepsini sil" (destructive), "Vazgeç". It is the only question of its kind in the app, because it is the only deletion without undo. Afterwards the sheet closes and Özet shows its [empty state](ozet.md#empty-ledger).
- **With the sample open,** "Yedek al" and "Yedek yükle" are disabled; the footer says "Örnek açıkken yedek alınmaz ve yüklenmez."

## Restore
`fileImporter`, then a sheet "Yedeği yükle", "Vazgeç" and "Yükle". **Nothing is written before "Yükle".**

1. The file's name and "243 kayıt".
2. **"Ne olacak?":** Eklenecek **12** · Değişecek **3** · Aynı kalacak **228**. Footer "Sende olup yedekte olmayan kayıtlar silinmez."
3. **"Değişecek kayıtlar",** when there are any: each with its name, "Şimdi 11.700,00 TL" and "Yedekte 12.100,00 TL". Further goals are in this list too. More than 20: the first 20, then "ve 14 kayıt daha".
4. **"Değişecek ayarlar":** the name, "Şimdi 40,00 TL", "Yedekte 41,20 TL". Also the main goal's name, price, monthly saving and contribution. A toggle "Bunları da yükle", on (`includesSettings`); off, they stay listed, in `ikincil`.
5. **"Onarılanlar",** when there are any: "2 alan okunamadı ve güvenli bir değerle dolduruldu."

(These numbers are an example.) Everything the same: "Bu yedekteki her şey sende zaten var." and only "Kapat". After "Yükle" the sheet closes and the line under the button says "12 kayıt eklendi, 3 kayıt değişti."

| Problem | Text, in an alert "Yedek açılamadı" |
|---|---|
| Not a backup | Bu dosya bu uygulamanın yedeği değil. |
| Another `surum` | Bu yedek uygulamanın başka bir sürümüyle yazılmış. |
| Can't be read | Dosya okunamadı. Dosyalar uygulamasında indirildiğinden emin ol. |
| No space | [Disk full](states.md#disk-full) |

## The lock and the cover
**Cover** (always, lock on or off): as soon as the scene isn't active, `systemBackground` with the one-colour wordmark **şıp** in `halka`, 120 pt wide, centred. No animation, and it covers open sheets too, so it is a window above everything.

**Lock** (when on): the same cover with `FilledButton` "Kilidi aç" at the bottom. Asks once by itself on opening and when the app returns from the background, not after Control Centre. `deviceOwnerAuthentication`, so the passcode is the fallback. Refused or cancelled: stays, with "Kilit açılmadı." above the button; it doesn't ask again by itself.
- Turning the lock on or off asks first. No passcode on the phone: the toggle stays off, with "Önce telefonuna bir parola koy."
- An alert or an error waits behind the lock and is shown after it opens.

## Largest text
A toggle's words wrap above the switch. In the preview "Şimdi" and "Yedekte" are two lines. On the lock the wordmark doesn't grow, the button does.

## VoiceOver
The covered content is hidden (`accessibilityHidden`), the cover says "Şıp kilitli". "Değişecek, 3 kayıt". A change reads "Market, şimdi 11.700 lira, yedekte 12.100 lira".

## Not here
No account, no appearance or language setting (iOS has them), no app rating, no merge choices per record, no PIN of our own.

## Texts

| Türkçe | English |
|---|---|
| Hedefler ve kur | Goals and rate |
| Dolar kuru | Dollar rate |
| Ses | Sound |
| Damla sesi | Drop sound |
| Hedefine para eklediğinde çalar. Sessiz modda çalmaz. | Plays when you add money to a goal. Silent mode keeps it quiet. |
| Kilit | Lock |
| %@ ile aç | Unlock with %@ |
| Parola ile aç | Unlock with passcode |
| Açılışta %@ sorulur; olmazsa telefonunun parolası. Bu ayar açıkken araç takımlarında tutar görünmez. | Asks for %@ when the app opens, or your phone's passcode if that fails. While this is on, widgets show no amounts. |
| Açılışta telefonunun parolası sorulur. Bu ayar açıkken araç takımlarında tutar görünmez. | Asks for your phone's passcode when the app opens. While this is on, widgets show no amounts. |
| Hatırlatmalar | Reminders |
| Taksit hatırlatmaları | Instalment reminders |
| Ne zaman | When |
| Aynı gün | On the day |
| %lld gün önce | one: %lld day before / other: %lld days before |
| Bildirimde tutar yazmaz. | Notifications show no amounts. |
| Bildirimlere iOS ayarlarından izin ver. | Allow notifications in iOS Settings. |
| iOS ayarlarını aç | Open iOS Settings |
| Yedek | Backup |
| Yedek al | Back up |
| Yedek yükle | Restore a backup |
| Yedek, bütün kayıtlarını içeren okunabilir bir dosyadır. Web uygulamasından aldığın yedek de açılır. | A backup is a readable file with all your records. Backups from the web app open too. |
| Yedek kaydedildi. | Backup saved. |
| Yedek kaydedilemedi | The backup couldn't be saved |
| Örneği kapat | Close the sample |
| Örnek açıkken yedek alınmaz ve yüklenmez. | Backups are off while the sample is open. |
| Gizlilik | Privacy |
| Kayıtların bu telefonda durur ve hiçbir sunucuya gönderilmez. Telefonunun iCloud yedeği açıksa o yedeğin içindedir. | Your records stay on this phone and are sent to no server. If your phone's iCloud backup is on, they are part of it. |
| Bütün verilerimi sil | Delete all my data |
| Bütün verilerin silinsin mi? | Delete all your data? |
| Bu geri alınamaz. Yedeğin yoksa önce yedek al. | This can't be undone. If you have no backup, make one first. |
| Hepsini sil | Delete everything |
| Hakkında | About |
| Sürüm | Version |
| Yedeği yükle | Restore backup |
| Yükle | Restore |
| %lld kayıt | one: %lld record / other: %lld records |
| Ne olacak? | What will happen |
| Eklenecek | To be added |
| Değişecek | To be replaced |
| Aynı kalacak | Unchanged |
| Sende olup yedekte olmayan kayıtlar silinmez. | Records you have that aren't in the backup are kept. |
| Değişecek kayıtlar | Records to be replaced |
| Değişecek ayarlar | Settings that change |
| Bunları da yükle | Restore these too |
| Şimdi %@ | Now %@ |
| Yedekte %@ | In the backup %@ |
| ve %lld kayıt daha | one: and %lld more record / other: and %lld more records |
| Onarılanlar | Repaired |
| %lld alan okunamadı ve güvenli bir değerle dolduruldu. | one: %lld field couldn't be read and was given a safe value. / other: %lld fields couldn't be read and were given safe values. |
| Bu yedekteki her şey sende zaten var. | You already have everything in this backup. |
| %lld kayıt eklendi, %lld kayıt değişti. | %lld added, %lld replaced. |
| Yedek açılamadı | The backup couldn't be opened |
| Bu dosya bu uygulamanın yedeği değil. | This file isn't a backup of this app. |
| Bu yedek uygulamanın başka bir sürümüyle yazılmış. | This backup was written by another version of the app. |
| Dosya okunamadı. Dosyalar uygulamasında indirildiğinden emin ol. | The file couldn't be read. Make sure it is downloaded in the Files app. |
| Kilidi aç | Unlock |
| Kilit açılmadı. | Not unlocked. |
| Önce telefonuna bir parola koy. | Set a passcode on your phone first. |
| Şıp kilitli | Şıp is locked |

## Backlinks
<!-- backlinks:start -->
- [Design, the rules every screen shares](../README.md)
- [Colours, the contrast check, shared parts and the screen briefs](../../implementations/2026-12-30-design-foundations.md)
- [Forms, settings, restore, the lock and the states](../../implementations/2026-12-30-forms-settings-lock.md)
- [Widgets, Siri and reminders](../../implementations/2026-12-30-widgets-siri-reminders.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
