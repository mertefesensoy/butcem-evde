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

1. **"Hedefler ve kur":** Birikim hedefi **900.000 TL** · Varlık başına hedef **100.000 TL** · Dolar kuru **40,00 TL**. Each opens its [form](forms.md), so its name is `gol`; the value is "Yok" when empty.
2. **"Ses":** toggle "Damla sesi", on. Footer "Hedefine para eklediğinde çalar. Sessiz modda çalmaz."
3. **"Kilit":** toggle "Face ID ile aç", off. Footer "Açılışta Face ID sorulur; olmazsa telefonunun parolası. Bu ayar açıkken araç takımlarında tutar görünmez." On a phone with Touch ID the word is Touch ID, without either it is "Parola ile aç".
4. **"Hatırlatmalar"** (wave 4): toggle "Taksitleri hatırlat", off; when on, a `Picker` "Ne zaman": "Aynı gün", "1 gün önce", "3 gün önce". Footer "Bildirimde tutar yazmaz." Permission is asked when the toggle is turned on. Refused in iOS: the toggle goes back off, with "Bildirimlere iOS ayarlarından izin ver." (also when they were turned off in iOS later; the toggle then stays on) and the button "iOS ayarlarını aç".
5. **"Yedek":** "Yedek al" (`square.and.arrow.up`) and "Yedek yükle" (`square.and.arrow.down`). Footer "Yedek, bütün kayıtlarını içeren bir dosyadır. Şifreli değildir; dosyayı alan herkes okuyabilir. Web uygulamasından aldığın yedek de açılır."
   **"Tablo"** under it: "Tablo olarak kaydet" (`tablecells`) saves the transactions as a CSV file for Numbers or Excel. Footer "Aylar bölümündeki kayıtların, Numbers ya da Excel için. Şifreli değildir ve yedek yerine geçmez." Off without records and with the sample; the footer then says why: "Aylar bölümünde henüz kayıt yok." or "Örnek açıkken tablo kaydedilmez." When it can't be written: "Dosya yazılamadı. Başka bir yer seçip yeniden dene."
6. **"Örnek veriler":** "Örnek verilerle gez" or "Örneği kapat". Footer as in [texts](../texts.md#sample-ledger).
7. **"Gizlilik":** "Kayıtların bu telefonda durur ve hiçbir sunucuya gönderilmez. Telefonunun iCloud yedeği açıksa o yedeğin içindedir." Under it the row "Gizlilik politikası", which opens the whole policy from the [store pack](../../../store/README.md) as a page inside the app. Apple asks for it there, and this way it needs no network and no address. A sentence with a gap that the owner has to fill in is left out until then.
8. **"Bütün verilerimi sil",** red. Not shown with the sample.
9. **"Hakkında":** Sürüm 1.0 (1). "Destek" opens the mail app; the address stands under it, so that it can be read without one.

- **Yedek al** opens the system's `fileExporter`. File name `Bütçem Evde yedek 2026-12-30.json`. After saving, a line under the button: "Yedek kaydedildi." Cancelling says nothing. If it fails, an alert "Yedek kaydedilemedi", "Dosya yazılamadı. Başka bir yer seçip yeniden dene."
- **Deleting everything** asks: "Bütün verilerin silinsin mi?", "Bu geri alınamaz. Yedeğin yoksa önce yedek al.", "Hepsini sil" (destructive), "Vazgeç". It is the only question of its kind in the app, because it is the only deletion without undo. Afterwards the sheet closes and Özet shows its [empty state](ozet.md#empty-ledger).
- **With the sample open,** "Yedek al" and "Yedek yükle" are disabled; the footer says "Örnek açıkken yedek alınmaz ve yüklenmez."

## Restore
`fileImporter`, then a sheet "Yedeği yükle", "Vazgeç" and "Yükle". **Nothing is written before "Yükle".** While the file is being read and that takes longer than 200 ms, the sheet shows the [skeleton](states.md#waiting). When the backup changes a record or a setting, "Yükle" asks "Kayıtlarının üzerine yazılsın mı?" with the number of records and "Bu geri alınamaz."; its button is "Yedeği yükle". A restore that only adds doesn't ask.

1. The file's name and "243 kayıt".
2. **"Ne olacak?":** Eklenecek **12** · Değişecek **3** · Aynı kalacak **228**. Footer "Sende olup yedekte olmayan kayıtlar silinmez." and, unless the records can't be read, "Bu geri alınamaz. Önce yedek alabilirsin."
   Then, whenever it would change, **"Eldeki para":** "Şimdi" and "Yükledikten sonra". Records from the file count in it, so it can change without any setting. When neither the file nor the phone has an opening amount: "Özet'te sorulur".
3. **"Değişecek kayıtlar",** when there are any: each with its name, a transaction also with its day, "Şimdi 11.700,00 TL" and "Yedekte 12.100,00 TL". Further goals are in this list too. More than 20: the first 20, then "ve 14 kayıt daha".
4. **"Değişecek ayarlar":** the name, "Şimdi 40,00 TL", "Yedekte 41,20 TL". Also the main goal's name, price, monthly saving and contribution. A toggle "Bunları da yükle", on (`includesSettings`); off, they stay listed, in `ikincil`.
5. **"Onarılanlar",** when there are any: "Yedekteki 2 alan okunamadı; yerine sıfır, boş ya da bugünün tarihi gelebilir. Yükledikten sonra kayıtlarını kontrol et."

(These numbers are an example.) Everything the same: "Bu yedekteki her şey sende zaten var." and only "Kapat". After "Yükle" the sheet closes and the line under the button says "12 kayıt eklendi, 3 kayıt değişti."

| Problem | Text, in an alert "Yedek açılamadı" |
|---|---|
| Not a backup | Bu dosya bu uygulamanın yedeği değil. Başka bir dosya seç. |
| Another `surum` | Bu yedek uygulamanın başka bir sürümüyle alınmış. Uygulamayı güncelleyip yeniden dene. |
| Can't be read | Dosya okunamadı. Dosyalar uygulamasında indirildiğinden emin ol. |
| It can't be written after "Yükle" | "Kaydedilmedi", "Yedek yüklenemedi, kayıtların değişmedi. Telefonunda yer olduğundan emin olup yeniden dene." The preview stays open |

## The lock and the cover
**Cover** (always, lock on or off): as soon as the scene isn't active, `systemBackground` with the shut house on the shore and under it the one-colour wordmark **bütçem evde** in `halka`, 200 pt wide, centred. No animation, and it covers open sheets too, so it is a window above everything.

**Lock** (when on): the same cover with `FilledButton` "Kilidi aç" at the bottom. Asks once by itself on opening and when the app returns from the background, not after Control Centre. `deviceOwnerAuthentication`, so the passcode is the fallback. Refused or cancelled: stays, with "Kilit açılmadı. Yeniden dene ya da telefonunun parolasını kullan." above the button, also announced (in large text the house makes room for it and the page scrolls); it doesn't ask again by itself.
- Turning the lock on or off asks first. Refused: the switch jumps back, with "Kilit ayarı değişmedi. Yeniden dene ya da telefonunun parolasını kullan." No passcode on the phone: the toggle stays off, with "Önce telefonuna bir parola koy."
- An alert or an error waits behind the lock and is shown after it opens.

## Largest text
A toggle's words wrap above the switch. In the preview "Şimdi" and "Yedekte" are two lines. On the lock the wordmark doesn't grow, the button does.

## VoiceOver
The covered content is hidden (`accessibilityHidden`), the lock says "Bütçem Evde kilitli" and the cover only "Bütçem Evde". "Değişecek, 3 kayıt". A change reads "Market, şimdi 11.700 lira, yedekte 12.100 lira".

## Not here
No account, no appearance or language setting (iOS has them), no app rating, no merge choices per record, no PIN of our own.

## Texts

| Türkçe |
|---|
| Hedefler ve kur |
| Dolar kuru |
| Ses |
| Damla sesi |
| Hedefine para eklediğinde çalar. Sessiz modda çalmaz. |
| Kilit |
| %@ ile aç |
| Parola ile aç |
| Açılışta %@ istenir; olmazsa telefonunun parolası. Bu ayar açıkken araç takımlarında tutar görünmez. |
| Açılışta telefonunun parolası istenir. Bu ayar açıkken araç takımlarında tutar görünmez. |
| Hatırlatmalar |
| Taksitleri hatırlat |
| Ne zaman |
| Aynı gün |
| %lld gün önce |
| Bildirimde tutar yazmaz. |
| Bildirimlere iOS ayarlarından izin ver. |
| iOS ayarlarını aç |
| Yedek |
| Yedek al |
| Yedek yükle |
| Yedek, bütün kayıtlarını içeren bir dosyadır. Şifreli değildir; dosyayı alan herkes okuyabilir. Web uygulamasından aldığın yedek de açılır. |
| Yedek kaydedildi. |
| Yedek kaydedilemedi |
| Dosya yazılamadı. Başka bir yer seçip yeniden dene. |
| Yedek yüklenemedi, kayıtların değişmedi. Telefonunda yer olduğundan emin olup yeniden dene. |
| Örneği kapat |
| Örnek açıkken yedek alınmaz ve yüklenmez. |
| Örnek açıkken tablo kaydedilmez. |
| Aylar bölümünde henüz kayıt yok. |
| Gizlilik |
| Kayıtların bu telefonda durur ve hiçbir sunucuya gönderilmez. Telefonunun iCloud yedeği açıksa o yedeğin içindedir. |
| Gizlilik politikası |
| Destek |
| Bütün verilerimi sil |
| Bütün verilerin silinsin mi? |
| Bu geri alınamaz. Yedeğin yoksa önce yedek al. |
| Hepsini sil |
| Hakkında |
| Sürüm |
| Yedeği yükle |
| Yükle |
| %lld kayıt |
| Ne olacak? |
| Şimdi |
| Yükledikten sonra |
| Özet'te sorulur |
| Eldeki paranın başlangıcı |
| Eklenecek |
| Değişecek |
| Aynı kalacak |
| Sende olup yedekte olmayan kayıtlar silinmez. |
| Bu geri alınamaz. Önce yedek alabilirsin. |
| Değişecek kayıtlar |
| Değişecek ayarlar |
| Bunları da yükle |
| Şimdi %@ |
| Yedekte %@ |
| ve %lld kayıt daha |
| ve %lld alan daha |
| Onarılanlar |
| Yedekteki %lld alan okunamadı; yerine sıfır, boş ya da bugünün tarihi gelebilir. Yükledikten sonra kayıtlarını kontrol et. |
| Bu yedekteki her şey sende zaten var. |
| %lld kayıt eklendi, %lld kayıt değişti. |
| Yedek açılamadı |
| Bu dosya bu uygulamanın yedeği değil. Başka bir dosya seç. |
| Bu yedek uygulamanın başka bir sürümüyle alınmış. Uygulamayı güncelleyip yeniden dene. |
| Dosya okunamadı. Dosyalar uygulamasında indirildiğinden emin ol. |
| Kilidi aç |
| Kilit açılmadı. Yeniden dene ya da telefonunun parolasını kullan. |
| Kilit ayarı değişmedi. Yeniden dene ya da telefonunun parolasını kullan. |
| Önce telefonuna bir parola koy. |
| Bütçem Evde kilitli |

## Backlinks
<!-- backlinks:start -->
- [Design, the rules every screen shares](../README.md)
- [Empty, sample, problems and undo](states.md)
- [The transactions as a table for a spreadsheet](../../implementations/2026-12-30-csv-table.md)
- [Colours, the contrast check, shared parts and the screen briefs](../../implementations/2026-12-30-design-foundations.md)
- [Forms, settings, restore, the lock and the states](../../implementations/2026-12-30-forms-settings-lock.md)
- [Widgets, Siri and reminders](../../implementations/2026-12-30-widgets-siri-reminders.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
