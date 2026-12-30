---
id: DESIGN-TEXTS
title: Words that appear on more than one screen
status: draft
date: 2026-12-30
owner: Mert Efe Şensoy
related: [DESIGN-RULES]
---

# Words that appear on more than one screen

The Turkish text is the key in Swift. Use these exactly: the same key with another English fails CI. `%@` is a finished text such as an amount, `%lld` a count.

`node scripts/design/texts.mjs hedef texts` prints the tables of those pages as JSON for a `Strings/` file, and fails if two pages disagree. Take only the keys you use.

## Buttons

| Türkçe | English |
|---|---|
| Kaydet | Save |
| Vazgeç | Cancel |
| Ekle | Add |
| Sil | Delete |
| Düzenle | Edit |
| Geri al | Undo |
| Bitti | Done |
| Kapat | Close |
| Tamam | OK |
| Yeniden dene | Try again |
| Ayarlar | Settings |
| Kayıt ekle | Add a record |
| Varlık ekle | Add an asset |
| Borç ekle | Add a debt |
| Alım ekle | Add a purchase |
| Fiyatları güncelle | Update prices |
| Dolar kurunu yaz | Enter the dollar rate |

## Figures

| Türkçe | English |
|---|---|
| Kalan | Left |
| Kalan borç | Remaining debt |
| Gelir | Income |
| Gider | Spending |
| Yatırım | Investing |
| Diğer | Other |
| Tasarruf oranı | Savings rate |
| Kâr / zarar | Gain / loss |
| %@ (%@) | %@ (%@) |
| %@ × %@ | %@ × %@ |
| Tarih | Date |
| Adet | Quantity |
| Alınan temettü | Dividends received |
| Varlık başına hedef | Target per asset |
| %lld / %lld ödendi | %lld of %lld paid |

## Something is missing

| Türkçe | English |
|---|---|
| kur bilgisi yok | no exchange rate |
| Gelir yazılmamış | No income entered |
| Bu ayda kayıt yok. | No records this month. |
| Dolarla tuttuğun %lld varlık sayılmadı: dolar kuru yazılmamış. | one: %lld asset held in dollars isn't counted: no dollar rate entered. / other: %lld assets held in dollars aren't counted: no dollar rate entered. |

## Sample ledger

| Türkçe | English |
|---|---|
| Örnek veriler | Sample data |
| Örnek verilerle gez | Look around with sample data |
| Örnek veriler uydurmadır ve kaydedilmez. | The sample data is made up and isn't saved. |

## Stored words and their labels

These Turkish words are stored in the backup and never change there. On screen they are labels. A dollar asset is stored as `USD`; its label in the currency picker is "Dolar", and amounts say USD.

| Türkçe | English |
|---|---|
| Transfer | Transfer |
| Devir | Carried over |
| Yatırım satışı | Investment sale |
| Hisse | Stocks |
| Altın | Gold |
| Fon | Funds |
| Döviz | Currency |
| Kripto | Crypto |
| Nakit | Cash |
| TL | TL |
| Dolar | US dollars |
| Kredi kartı | Credit card |
| Kredi | Loan |
| Maaş | Salary |
| Ek gelir | Extra income |
| Diğer gelir | Other income |
| Market | Groceries |
| Kira | Rent |
| Kredi kartı ödemesi | Credit card payment |
| Kredi taksiti | Loan instalment |
| Elektrik | Electricity |
| Su | Water |
| Doğal gaz | Natural gas |
| Telefon | Phone |
| İnternet ve TV | Internet and TV |
| Ulaşım ve araç | Transport and car |
| Harçlık | Allowance |
| Sağlık | Health |
| Eğitim | Education |
| Tatil ve eğlence | Holidays and leisure |
| Vergi ve sigorta | Tax and insurance |
| Ev bakım ve eşya | Home and furniture |
| Nakit harcama | Cash spending |
| Banka faizi ve masrafı | Bank interest and fees |
| Hisse alımı | Buying stocks |
| Altın alımı | Buying gold |
| Döviz alımı | Buying currency |
| Yatırım hesabına aktarım | Moved to investment account |
| Diğer yatırım | Other investment |
| Hesaplar arası transfer | Between accounts |
| Kısa vadeli fon | Short-term fund |
| Önceki aydan devir | From last month |

## Backlinks
<!-- backlinks:start -->
- [Design, the rules every screen shares](README.md)
- [Settings, backup, restore and the lock](screens/settings-restore-lock.md)
- [Colours, the contrast check, shared parts and the screen briefs](../implementations/2026-12-30-design-foundations.md)
<!-- backlinks:end -->
