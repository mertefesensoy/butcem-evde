---
id: SCREEN-AYLAR
title: Aylar, the months
status: draft
date: 2026-12-30
owner: Mert Efe Şensoy
related: [DESIGN-RULES, SRS]
---

# Aylar

[Shared rules](../README.md) · [FR-TRX-002](../../srs/SRS.md#fr-trx-002) · [FR-TRX-003](../../srs/SRS.md#fr-trx-003) · [FR-LAK-003](../../srs/SRS.md#fr-lak-003) · [FR-STO-004](../../srs/SRS.md#fr-sto-004)

**What the person wants:** what did a month leave me, where did it go, and let me fix a record.

## The list of months
Large title "Aylar", "Ayarlar" leading, "Kayıt ekle" trailing (today's date). One section per year, newest first, header "2026". Every month from the first record to this one is there, and later ones if they have records.

`NavigationLink` rows, each an `AmountRow`: "Aralık" with **+30.940 TL**, note "Gelir 84.500 TL, gider 53.560 TL". Then Kasım **+28.928 TL**, Ekim **+26.964 TL**, … Ocak **+15.984 TL**; under "2025" Aralık **+27.772 TL**, … Eylül **+16.600 TL**. The amount is `gelir` with "+", `kotu` with "-", primary at 0. A month without records: note "Kayıt yok", no amount.

Empty months are left out after today and in years without a record: one record with a wrong year would otherwise put hundreds of empty rows around this month (`monthsToList`).

The tab opens on this list and remembers the open month while the app runs. No chart: the twelve months are drawn on Özet.

<a id="search"></a>
### Search
iOS's search field under the title, "Kayıt ara", always in sight ([ADR-0027](../../architecture/adr/0027-search-on-aylar.md), [FR-TRX-007](../../srs/SRS.md#fr-trx-007)). While there is something in it, one section takes the place of the months: header "16 kayıt", newest first, each a row with its symbol, "Market" and **11.700,00 TL**, note "5 Aralık 2026" and the person's own note after a "·". Tap, swipe and long press do what they do on a month's page. No sum: the results can mix income and spending. Without a result: "“zzz” ile eşleşen kayıt yok." and under it "Kategori, not, gün, ay, yıl ya da tutarın başını yazabilirsin." A found row's name is teal, like everything that opens a record. A second after the typing stops VoiceOver hears "16 kayıt", or that nothing fits.

## A month (pushed, inline title "Aralık 2026")
"Kayıt ekle" trailing uses today in this month and the first day in any other.

1. **`FigureHeader`:** Ay sonucu, **+30.940 TL**, "Gelirden gider çıkınca kalan", and a [copy button](states.md#copying). In the primary colour: the sign says it.
2. **The month's figures:** bowl and Tasarruf oranı **%36,6** · ● Gelir 84.500 TL · ● Gider 53.560 TL · ● Yatırım 15.600 TL. Footer, unless there is no income: "Tasarruf oranı, gelirinin harcamadığın payıdır; yatırımların harcama sayılmaz." No income or a negative rate: as on [Özet](ozet.md#4-aralık-2026).
3. **"Giderler",** largest first, each a `DisclosureGroup` with an `AmountRow` and a `CompareBar` in `gider` under it (1 is the largest category). This is the screen's one chart. Each category in 3 to 6 has its [symbol](../README.md#symbols-and-scenes), with the bead in the colour of its kind.
   Kira 23.400 TL · Kredi kartı ödemesi 14.300 TL · Market 11.700 TL · Ulaşım ve araç 3.250 TL · Elektrik 910 TL
4. **"Gelirler":** Maaş 78.000 TL · Ek gelir 6.500 TL. No bars.
5. **"Yatırımlar":** Hisse alımı 15.600 TL. No bars.
6. **"Diğer hareketler":** transfers, sales and carry-overs, footer "Bunlar gelir, gider ve yatırım toplamlarına katılmaz." Left out when there are none.

**Open a category** and its records appear, oldest first: "15 Aralık" with **14.300,00 TL**, note the person's own note if there is one. A tap edits. A swipe from the right [asks and deletes](states.md#deleting), with the [undo bar](states.md#undo); "Düzenle" and "Kopyala" are also in the context menu and among VoiceOver's actions.

**A month without records:** figures 1 and 2 are left out; "Bu ayda kayıt yok." and the button "Kayıt ekle".

## Largest text
Rows become columns, the bowl goes above its text, bars keep the full width. The disclosure arrow stays trailing. Nothing is hidden.

## VoiceOver
"Aralık, Gelir 84.500 lira, gider 53.560 lira, +30.940 lira" (`spokenNote`). A category: "Kira, 23.400 lira". A record: "15 Aralık, 14.300,00 lira", actions "Düzenle" and "Sil". Year headers are headings.

## Not here
No lake, no pie, no budget limit per category, no comparison with the month before, no colour for "too much". Card instalments don't appear by themselves: they are inside the card payment the person wrote down.

## Texts

| Türkçe |
|---|
| Kayıt ara |
| “%@” ile eşleşen kayıt yok. |
| Kategori, not, gün, ay, yıl ya da tutarın başını yazabilirsin. |
| Tasarruf oranı, gelirinin harcamadığın payıdır; yatırımların harcama sayılmaz. |
| Gelir %@, gider %@ |
| Kayıt yok |
| Ay sonucu |
| Gelirden gider çıkınca kalan |
| Giderler |
| Gelirler |
| Yatırımlar |
| Diğer hareketler |

## Backlinks
<!-- backlinks:start -->
- [Design, the rules every screen shares](../README.md)
- [Özet, the summary](ozet.md)
- [Colours, the contrast check, shared parts and the screen briefs](../../implementations/2026-12-30-design-foundations.md)
- [Özet, Aylar, Yatırım and Borç](../../implementations/2026-12-30-list-screens.md)
- [Fixes after the design review and the attack with extreme data](../../implementations/2026-12-30-review-fixes.md)
- [2026-12-31 — Searching the records on Aylar](../../implementations/2026-12-31-search-records.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
