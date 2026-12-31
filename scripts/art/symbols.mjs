/**
 * symbols.mjs: the app's own symbols, one drawing for each category and each kind of asset.
 *
 * Every symbol is drawn on a grid of 24 with one line (1.8, round ends) and exactly one solid round bead: the
 * clasp's dot of the wallet in the app icon, which is also the bead over the lake. The bead is always the part
 * that does the work: the lamp's light, the key's hole, the signal's source.
 *
 * What a symbol may never show is in DESIGN.md under "Never": no teardrop (Su is a tap with a round bead), no
 * coin, no wallet, no piggy bank, no rising bars. Money is an envelope or a banknote.
 *
 * `lines` are open or closed paths that get the line; `bead` is [x, y] or [x, y, r].
 */
const R = 2.1;
const ring = (x, y, r) => `M${x - r} ${y}a${r} ${r} 0 1 1 ${2 * r} 0a${r} ${r} 0 1 1 ${-2 * r} 0Z`;
const box = (x, y, w, h, r) => `M${x + r} ${y}h${w - 2 * r}a${r} ${r} 0 0 1 ${r} ${r}v${h - 2 * r}a${r} ${r} 0 0 1 ${-r} ${r}h${-(w - 2 * r)}a${r} ${r} 0 0 1 ${-r} ${-r}v${-(h - 2 * r)}a${r} ${r} 0 0 1 ${r} ${-r}Z`;

export const LINE = 1.8;
export const BEAD = R;
export const SYMBOLS = {
    // Income
    maas: { of: 'salary', lines: [box(3, 5.5, 18, 13, 2.6), 'M3.8 7.2L12 12.2L20.2 7.2'], bead: [12, 13.4] },
    'ek-gelir': { of: 'extraIncome', lines: ['M10 7v11M4.5 12.5h11', ], bead: [18.6, 5.8] },
    'diger-gelir': { of: 'otherIncome', lines: ['M3.5 13.5v3.6a2.6 2.6 0 0 0 2.6 2.6h11.8a2.6 2.6 0 0 0 2.6 -2.6v-3.6h-4.7l-1.5 2.4h-4.6l-1.5 -2.4Z', 'M12 3.4v2.2'], bead: [12, 9.6] },
    // Spending
    market: { of: 'groceries', lines: ['M3.4 10.6h17.2l-1.7 7.5a2.4 2.4 0 0 1 -2.3 1.9h-9.2a2.4 2.4 0 0 1 -2.3 -1.9Z', 'M7.6 10.4l2.6 -5.6M16.4 10.4l-2.6 -5.6'], bead: [12, 15.3] },
    kira: { of: 'rent', lines: [ring(8, 8.6, 4.9), 'M11.6 12.1l7.9 7.9M16.6 17.1l2.5 -2.5'], bead: [8, 8.6, 1.9] },
    'kredi-karti': { of: 'cardPayment', lines: [box(2.8, 5.2, 18.4, 13.6, 2.8), 'M3 9.6h18'], bead: [16.6, 14.4, 1.9] },
    'kredi-taksiti': { of: 'loanInstalment', lines: ['M6.6 3.4h7.2l4.6 4.6v10a2.6 2.6 0 0 1 -2.6 2.6h-9.2a2.6 2.6 0 0 1 -2.6 -2.6v-12a2.6 2.6 0 0 1 2.6 -2.6Z', 'M8 9.2h4M8 13h2.4'], bead: [14, 16, 1.9] },
    elektrik: { of: 'electricity', lines: ['M9.2 17.2v-1.6c0 -1.2 -3.4 -2.5 -3.4 -6.2a6.2 6.2 0 0 1 12.4 0c0 3.7 -3.4 5 -3.4 6.2v1.6Z', 'M10 20.6h4'], bead: [12, 9.6] },
    su: { of: 'water', lines: ['M3.4 8.2h9.4a5 5 0 0 1 5 5v0.8h-4.2v-0.6a1.2 1.2 0 0 0 -1.2 -1.2h-9', 'M8.6 8v-3.4M5.6 4.4h6'], bead: [15.7, 18.9] },
    'dogal-gaz': { of: 'gas', lines: ['M12.4 3.2c0.5 3.6 5.6 5.7 5.6 11a6 6 0 0 1 -12 0c0 -2.3 1.1 -3.8 2.3 -5c0.4 1.2 1 1.9 1.9 2.2c-0.5 -3.2 0.4 -6.3 2.2 -8.2Z'], bead: [12, 15.6] },
    telefon: { of: 'phone', lines: [box(6.4, 2.8, 11.2, 18.4, 2.8), 'M10.8 5.8h2.4'], bead: [12, 17, 1.7] },
    internet: { of: 'internet', lines: ['M3.2 10.2a12.6 12.6 0 0 1 17.6 0', 'M6.7 14a7.6 7.6 0 0 1 10.6 0'], bead: [12, 18] },
    ulasim: { of: 'transport', lines: [ring(12, 12, 8.8), 'M3.6 10.6l5.6 0.7M20.4 10.6l-5.6 0.7M12 15.2v5.4'], bead: [12, 12, 2.6] },
    harclik: { of: 'pocketMoney', lines: ['M4.6 4h14.8v11.2a2 2 0 0 1 -1.1 1.8l-5.2 2.8a2.4 2.4 0 0 1 -2.2 0l-5.2 -2.8a2 2 0 0 1 -1.1 -1.8Z', 'M4.8 8.4h14.4'], bead: [12, 13] },
    saglik: { of: 'health', lines: ['M6.4 3.6h-1.8v4.8a4.6 4.6 0 0 0 9.2 0v-4.8h-1.8', 'M9.2 13.2v2.2a4.8 4.8 0 0 0 9.6 0v-1.6'], bead: [18.8, 11.4] },
    egitim: { of: 'education', lines: ['M12 5l9.4 4.4l-9.4 4.4l-9.4 -4.4Z', 'M6.4 11.6v4.2c0 1.5 2.5 2.8 5.6 2.8s5.6 -1.3 5.6 -2.8v-4.2', 'M21.2 9.6v4.4'], bead: [21.2, 16, 1.7] },
    tatil: { of: 'leisure', lines: ['M3.4 12.6a7.8 7.8 0 0 1 14.6 -5.2Z', 'M10.8 10.2l3.9 10', 'M3.4 20.4h17.2'], bead: [18.9, 16.6, 2] },
    vergi: { of: 'taxAndInsurance', lines: ['M12 3l7.4 2.7v5.5c0 4.7 -3 8 -7.4 9.8c-4.4 -1.8 -7.4 -5.1 -7.4 -9.8v-5.5Z'], bead: [12, 11.6] },
    ev: { of: 'home', lines: ['M3.4 11.4l8.6 -7.4l8.6 7.4', 'M5.6 9.8v8a2.2 2.2 0 0 0 2.2 2.2h8.4a2.2 2.2 0 0 0 2.2 -2.2v-8'], bead: [12, 14] },
    nakit: { of: 'cashSpending', lines: [box(2.6, 6, 18.8, 12, 2.4), 'M6 9.4v0.01M18 14.6v0.01'], bead: [12, 12, 2.5] },
    banka: { of: 'bankCharges', lines: ['M3.6 9.8l8.4 -6.2l8.4 6.2Z', 'M6.4 13v4.4M12 13v4.4M17.6 13v4.4M3.6 20.4h16.8'], bead: [12, 7.6, 1.2] },
    diger: { of: 'other', lines: [ring(5.2, 12, 1.8), ring(18.8, 12, 1.8)], bead: [12, 12, 2.6] },
    // Investing
    hisse: { of: 'stockPurchase', lines: ['M10.6 5a8 8 0 1 0 8.4 8.4h-8.4Z'], bead: [16.4, 7.6, 2.5] },
    altin: { of: 'goldPurchase', lines: ['M3 18.6l2.4 -7h8.2l2.4 7Z', 'M5.6 11.4l4.6 -4.6h7.4l3.4 6.4l-4.8 5.2M13.8 11.4l3.8 -4.4'], bead: [9.5, 15.2, 1.4] },
    doviz: { of: 'currencyPurchase', lines: ['M4 9a8.4 8.4 0 0 1 15 -1.6M19.4 3.6v4h-4', 'M20 15a8.4 8.4 0 0 1 -15 1.6M4.6 20.4v-4h4'], bead: [12, 12] },
    'yatirim-hesabi': { of: 'investmentAccount', lines: ['M3.2 12h9.4M9.2 8l4 4l-4 4', 'M13.4 4h4.4a2.8 2.8 0 0 1 2.8 2.8v10.4a2.8 2.8 0 0 1 -2.8 2.8h-4.4'], bead: [17, 12, 1.7] },
    'diger-yatirim': { of: 'otherInvestment', lines: ['M12 15.6v-6', 'M12 10.4c0 -3.6 -2.4 -5.8 -6.8 -5.8c0 3.8 2.4 5.8 6.8 5.8Z', 'M12 12.6c0 -3 2.2 -4.8 6 -4.8c0 3.2 -2.2 4.8 -6 4.8Z'], bead: [12, 18.4] },
    // What isn't counted
    'yatirim-satisi': { of: 'investmentSale', lines: ['M3.6 11.4v6a2.6 2.6 0 0 0 2.6 2.6h11.6a2.6 2.6 0 0 0 2.6 -2.6v-6', 'M12 12.4v-8.6M8.2 7.4l3.8 -3.8l3.8 3.8'], bead: [12, 16.4, 1.6] },
    transfer: { of: 'betweenAccounts', lines: [box(2.8, 2.8, 7.4, 7.4, 2.2), box(13.8, 13.8, 7.4, 7.4, 2.2), 'M13.4 5.4h2.6a2.4 2.4 0 0 1 2.4 2.4v2.4M10.6 18.6h-2.6a2.4 2.4 0 0 1 -2.4 -2.4v-2.4'], bead: [12, 12, 1.7] },
    'kisa-vadeli-fon': { of: 'shortTermFund', lines: ['M6 3.6h12M6 20.4h12', 'M7.6 3.8v2.6c0 3 4.4 3.6 4.4 5.6c0 2 -4.4 2.6 -4.4 5.6v2.6M16.4 3.8v2.6c0 3 -4.4 3.6 -4.4 5.6c0 2 4.4 2.6 4.4 5.6v2.6'], bead: [12, 17.2, 1.7] },
    devir: { of: 'fromLastMonth', lines: ['M11 20h-4.6a2.6 2.6 0 0 1 -2.6 -2.6v-9a2.6 2.6 0 0 1 2.6 -2.6h11.2a2.6 2.6 0 0 1 2.6 2.6v3', 'M8 3.4v4M16 3.4v4M4 10.6h16', 'M14.6 17.6h6.2M18 14.6l3 3l-3 3'], bead: [10.6, 15.2, 1.8] },
    // A word of the person's own, and what only an asset can be
    kendi: { of: 'own', lines: ['M4 5.8v5.4a2.6 2.6 0 0 0 0.8 1.8l7.2 7.2a2.4 2.4 0 0 0 3.4 0l5 -5a2.4 2.4 0 0 0 0 -3.4l-7.2 -7.2a2.6 2.6 0 0 0 -1.8 -0.8h-5.2a2.2 2.2 0 0 0 -2.2 2Z'], bead: [9, 8.8, 1.8] },
    hedef: { of: 'goal', lines: ['M3.4 11h17.2c0 5.4 -3.8 8.6 -8.6 8.6s-8.6 -3.2 -8.6 -8.6Z'], bead: [12, 5.4] },
    fon: { of: 'fund', lines: ['M12 3.6l8.6 4.2l-8.6 4.2l-8.6 -4.2Z', 'M3.4 12.2l8.6 4.2l8.6 -4.2', 'M3.4 16.4l6 2.9M20.6 16.4l-6 2.9'], bead: [12, 20.4, 1.5] },
    kripto: { of: 'crypto', lines: ['M12 2.8l8 4.6v9.2l-8 4.6l-8 -4.6v-9.2Z', 'M4.4 7.6l5.6 3.2M19.6 7.6l-5.6 3.2M12 14.6v6.2'], bead: [12, 12] },
};
