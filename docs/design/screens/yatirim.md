---
id: SCREEN-YATIRIM
title: Yatırım, the investments
status: draft
date: 2026-12-30
owner: Mert Efe Şensoy
related: [DESIGN-RULES, SRS]
---

# Yatırım

[Shared rules](../README.md) · [FR-AST-001](../../srs/SRS.md#fr-ast-001) to [005](../../srs/SRS.md#fr-ast-005)

**What the person wants:** what is it worth, what did it bring, and let me put in today's prices.

Large title "Yatırım", "Ayarlar" leading, "Varlık ekle" trailing. A native list, no lake, no chart.

1. **`FigureHeader`:** Portföy, **188.200 TL**, "Kripto, nakit ve hedef hesabı hariç".
   Then an `AmountRow`: Toplam getiri **+25.100 TL**, note "Temettü dahil", in `gelir` or `kotu` with its sign.
2. **Two buttons as rows:** "Fiyatları güncelle", note "Son fiyat 29 Aralık 2026" (the oldest price day among the assets) · "Varlık başına hedef", trailing "100.000 TL" or "Yok".
3. **"Hedefe ilerleme"** (only with a target): "188.200 / 400.000 TL" and **%47,1**, a `ProgressView` tinted `yatirim` under it. Footer "4 varlık, varlık başına 100.000 TL".
4. **"Varlıklar",** largest first, each a `DisclosureGroup`:

   | Name | Value | Note |
   |---|---:|---|
   | Örnek Hisse A | 51.200 TL | +%34,7 · hedefin %51,2 kadarı |
   | Gram altın | 47.200 TL | +%22,9 · hedefin %47,2 kadarı |
   | Örnek Hisse B | 46.000 TL | -%12,4 · hedefin %46,0 kadarı |
   | Örnek Fon | 43.800 TL | +%21,7 · hedefin %43,8 kadarı |

   Without a target the note is the kind: "+%34,7 · Hisse". The gain is `gelir` or `kotu`, the rest `ikincil`.
   **Open:** Adet 400 · Fiyat 128,00 TL, note "29 Aralık 2026" · Ortalama maliyet 95,00 TL · Toplam maliyet 38.000 TL · Kâr / zarar **+13.200 TL** · Alınan temettü 1.800 TL · "Alım ekle" · "Düzenle".
5. **"Kripto":** the same rows. Örnek Coin **36.000 TL**, note "+%4,2" and nothing about the target, which doesn't cover crypto · open: Adet 120 · Fiyat 7,50 USD.
6. **"Nakit":** Vadesiz hesap **15.000 TL**; a tap edits.
7. Footer of the last section, when the goal account has something: "Hedef hesabındaki varlıklar Hedef sekmesinde."

A swipe deletes with [undo](states.md#undo).

## A dollar asset
Its value in lira uses today's rate; the price, average cost and dividend stay in dollars.

**With a purchase rate** (Örnek Coin, bought at 32, today 40): Toplam maliyet **34.560 TL** · Kâr / zarar **+1.440 TL**, exchange gain included, note "Dolar olarak -180 USD (-%16,7)". A gain in lira and a loss in dollars at once is right; both are shown so nobody has to wonder.

**Without one** (the same coin from an old backup): the row's note is "kur bilgisi yok · -%16,7 dolar olarak". Open: Toplam maliyet **1.080 USD** · Kâr / zarar **-180 USD (-%16,7)** · a `MissingNote` "Alış kuru yazılmamış, bu yüzden lira kârı bilinmiyor." · the button "Alış kurunu yaz", which opens [the asset form](forms.md#varlık) at that field.
**The total is then partial:** "Toplam getiri, eksik", and under it "1 varlık sayılmadı: kur bilgisi yok." Only assets of the portfolio count here (`portfolio.leftOut`); a coin without a rate doesn't make the portfolio partial. When no asset's return is known (`hasNoReturn`), the row says "kur bilgisi yok" instead of a figure.

**No rate for today** (`Dolar kuru` empty): the asset's value is "kur bilgisi yok", the header is "Portföy, eksik" when it belongs to the portfolio, and the note and button of [Özet](ozet.md#2-what-is-missing-only-when-something-is) stand under the header.

## Empty
`ContentUnavailableView`: symbol `chart.line.uptrend.xyaxis`, "Henüz varlık yok", "Hisse, altın, fon, döviz, kripto ve nakit varlıklarını ekle.", `FilledButton` "Varlık ekle".

## Largest text
Rows become columns: name, value, note. "188.200 / 400.000 TL" may break at the slash.

## VoiceOver
"Örnek Hisse B, -%12,4 · hedefin %46,0 kadarı, 46.000 lira". Without a rate: "Örnek Coin, kur bilgisi yok · -%16,7 dolar olarak, 36.000 lira". The progress bar is hidden; its row says both numbers.

## Not here
No live prices, no price chart, no ranking of best and worst, no "al" or "sat", no arrows, no bowls: a holding is never "done". The return after inflation, if it is built, is one row under Toplam getiri.

## Texts

| Türkçe | English |
|---|---|
| Portföy | Portfolio |
| Portföy, eksik | Portfolio, partial |
| Kripto, nakit ve hedef hesabı hariç | Without crypto, cash and the goal account |
| Toplam getiri | Total return |
| Toplam getiri, eksik | Total return, partial |
| Temettü dahil | Dividends included |
| Son fiyat %@ | Last price %@ |
| Yok | None |
| Hedefe ilerleme | Progress to target |
| %lld varlık, varlık başına %@ | one: %lld asset, %@ per asset / other: %lld assets, %@ per asset |
| Varlıklar | Assets |
| %@ · hedefin %@ kadarı | %@ · %@ of target |
| %@ · %@ | %@ · %@ |
| Fiyat | Price |
| Ortalama maliyet | Average cost |
| Toplam maliyet | Total cost |
| Hedef hesabındaki varlıklar Hedef sekmesinde. | Assets in the goal account are on the Goal tab. |
| Dolar olarak %@ | In dollars %@ |
| kur bilgisi yok · %@ dolar olarak | no exchange rate · %@ in dollars |
| Alış kuru yazılmamış, bu yüzden lira kârı bilinmiyor. | No exchange rate at purchase, so the gain in lira isn't known. |
| Alış kurunu yaz | Enter the purchase rate |
| %lld varlık sayılmadı: kur bilgisi yok. | one: %lld asset isn't counted: no exchange rate. / other: %lld assets aren't counted: no exchange rate. |
| Henüz varlık yok | No assets yet |
| Hisse, altın, fon, döviz, kripto ve nakit varlıklarını ekle. | Add your stocks, gold, funds, currency, crypto and cash. |

## Backlinks
<!-- backlinks:start -->
- [Design, the rules every screen shares](../README.md)
- [Empty, sample, problems and undo](states.md)
- [Colours, the contrast check, shared parts and the screen briefs](../../implementations/2026-12-30-design-foundations.md)
- [Özet, Aylar, Yatırım and Borç](../../implementations/2026-12-30-list-screens.md)
- [Requirements traceability (generated)](../../testing/TRACEABILITY.md)
<!-- backlinks:end -->
