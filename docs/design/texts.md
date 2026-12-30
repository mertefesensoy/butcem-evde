---
id: DESIGN-TEXTS
title: Words that appear on more than one screen
status: draft
date: 2026-12-30
owner: Mert Efe Şensoy
related: [DESIGN-RULES]
---

# Words that appear on more than one screen

The Turkish text is the key in Swift. Use these exactly. `%@` is a finished text such as an amount, `%lld` a count.

`node scripts/design/texts.mjs hedef texts` prints the tables of those pages as JSON for a `Strings/` file. Take only the keys you use.

## Buttons

| Türkçe |
|---|
| Kaydet |
| Vazgeç |
| Ekle |
| Sil |
| Düzenle |
| Geri al |
| Bitti |
| Kapat |
| Tamam |
| Yeniden dene |
| Ayarlar |
| Kayıt ekle |
| Varlık ekle |
| Borç ekle |
| Alım ekle |
| Fiyatları güncelle |
| Dolar kurunu yaz |

## Figures

| Türkçe |
|---|
| Kalan |
| Kalan borç |
| Gelir |
| Gider |
| Yatırım |
| Diğer |
| Tasarruf oranı |
| Kâr / zarar |
| %@ (%@) |
| %@ × %@ |
| Tarih |
| Adet |
| Alınan temettü |
| Varlık başına hedef |
| %lld / %lld ödendi |

## Something is missing

| Türkçe |
|---|
| kur bilgisi yok |
| Gelir yazılmamış |
| Bu ayda kayıt yok. |
| Dolarla tuttuğun %lld varlık sayılmadı: dolar kuru yazılmamış. |

## Sample ledger

| Türkçe |
|---|
| Örnek veriler |
| Örnek verilerle gez |
| Örnek veriler uydurmadır ve kaydedilmez. |

## Stored words and their labels

These Turkish words are stored in the backup and never change there. On screen they are labels. A dollar asset is stored as `USD`; its label in the currency picker is "Dolar", and amounts say USD.

| Türkçe |
|---|
| Transfer |
| Devir |
| Yatırım satışı |
| Hisse |
| Altın |
| Fon |
| Döviz |
| Kripto |
| Nakit |
| TL |
| Dolar |
| Kredi kartı |
| Kredi |
| Maaş |
| Ek gelir |
| Diğer gelir |
| Market |
| Kira |
| Kredi kartı ödemesi |
| Kredi taksiti |
| Elektrik |
| Su |
| Doğal gaz |
| Telefon |
| İnternet ve TV |
| Ulaşım ve araç |
| Harçlık |
| Sağlık |
| Eğitim |
| Tatil ve eğlence |
| Vergi ve sigorta |
| Ev bakım ve eşya |
| Nakit harcama |
| Banka faizi ve masrafı |
| Hisse alımı |
| Altın alımı |
| Döviz alımı |
| Yatırım hesabına aktarım |
| Diğer yatırım |
| Hesaplar arası transfer |
| Kısa vadeli fon |
| Önceki aydan devir |

## Backlinks
<!-- backlinks:start -->
- [Design, the rules every screen shares](README.md)
- [Settings, backup, restore and the lock](screens/settings-restore-lock.md)
- [Colours, the contrast check, shared parts and the screen briefs](../implementations/2026-12-30-design-foundations.md)
<!-- backlinks:end -->
