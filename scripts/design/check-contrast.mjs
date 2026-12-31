#!/usr/bin/env node
/**
 * check-contrast.mjs: every pair of text and background the app may draw, and every mark that
 * carries meaning, in light and dark.
 *
 *   node scripts/design/check-contrast.mjs
 *
 * Contract
 *   in : TOKENS from tokens.mjs, the iOS semantic colours below, PAIRS, and the app's Swift files.
 *   out: one line per pair and appearance. Exit 1 when
 *          - text is under 4.5:1 or a mark under 3:1 (NFR-A11Y-001),
 *          - a generated colour file is out of date (tokens.mjs),
 *          - a Swift file uses a colour this list can't vouch for (iOS's secondary or tertiary label
 *            colours, or a colour written as numbers). A line may opt out with a reason:
 *            `// contrast: vibrant on the Lock Screen`,
 *          - the brand's generated file has a colour that differs from the token of its name,
 *          - one of KNOWN_BAD passes: the check itself would be broken.
 *   Large text gets no discount: 4.5:1 everywhere.
 *   A pair that isn't in PAIRS isn't allowed in the app. Add it here first.
 *   covers: NFR-A11Y-001
 *
 * Maths: WCAG 2 relative luminance. L = 0.2126 R + 0.7152 G + 0.0722 B, each channel c/255 made
 * linear (c/12.92 up to 0.03928, else ((c+0.055)/1.055)^2.4); ratio = (lighter+0.05)/(darker+0.05).
 * A translucent colour is first laid over its background: c = a·front + (1-a)·back, per channel.
 *
 * Adapted from the owner's Valentine Pomodoro repository.
 */
import fs from 'node:fs';
import path from 'node:path';
import { ROOT, TOKENS, parse, problems } from './tokens.mjs';

/**
 * iOS semantic colours, sRGB. Apple's guidelines show them only as pictures; these are the values
 * UIKit has resolved to since iOS 13, so a new iOS version may need a look here.
 * Dark sheets are drawn one step lighter ("elevated"), so they are surfaces of their own.
 */
const SURFACES = {
    page: { light: '#F2F2F7', dark: '#000000' }, // systemGroupedBackground
    cell: { light: '#FFFFFF', dark: '#1C1C1E' }, // secondarySystemGroupedBackground
    sheetPage: { light: '#F2F2F7', dark: '#1C1C1E' }, // the same two inside a sheet
    sheetCell: { light: '#FFFFFF', dark: '#2C2C2E' },
    widget: { light: '#FFFFFF', dark: '#000000' }, // systemBackground
};
const SYSTEM = {
    label: { light: '#000000', dark: '#FFFFFF' },
    white: { light: '#FFFFFF', dark: '#FFFFFF' },
    systemFill: { light: '#787880@0.2', dark: '#787880@0.36' }, // the strongest grey iOS puts behind a bar
    tertiaryFill: { light: '#767680@0.12', dark: '#767680@0.24' }, // tertiarySystemFill, an unselected chip
    secondaryLabel: { light: '#3C3C43@0.6', dark: '#EBEBF5@0.6' },
};
const TEXT = 4.5;
const MARK = 3;
const plain = ['page', 'cell', 'sheetPage', 'sheetCell'];

/** `on` is a surface or colour, or [front, back] when a translucent fill lies between. `modes` is for a pair used only then. */
const PAIRS = [
    { fg: 'label', on: [...plain, 'widget'], min: TEXT, use: 'primary text' },
    { fg: 'label', on: plain.map((s) => ['tertiaryFill', s]), min: TEXT, use: 'text on an unselected chip' },
    { fg: 'ikincil', on: [...plain, 'widget'], min: TEXT, use: 'secondary text, section headers and footers, prompts' },
    { fg: 'gol', on: [...plain, 'widget'], min: TEXT, use: 'buttons and links written as text' },
    { fg: 'golUstu', on: ['gol'], min: TEXT, use: 'text on a filled button or a selected chip' },
    { fg: 'gelir', on: plain, min: TEXT, use: 'a gain, always with its + sign' },
    { fg: 'kotu', on: plain, min: TEXT, use: 'a loss or a debt, always with its minus sign or its word' },
    { fg: 'derin', on: ['sig'], min: TEXT, use: 'text on the sky of a lake' },
    { fg: 'white', on: ['derin'], min: TEXT, use: 'text where water covers it' },
    { fg: 'derin', on: ['uzak'], min: TEXT, use: 'text on a lake\'s far bank' },
    { fg: 'white', on: ['dip', 'enDip'], min: TEXT, use: 'text in the depth of a lake' },
    { fg: 'derin', on: ['white'], min: TEXT, use: "the lake button's label" },

    { fg: 'derin', on: ['sig'], min: MARK, use: "the water's surface, the dotted goal line, the lake button's ring" },
    { fg: 'white', on: ['derin'], min: MARK, use: 'the lake button under water' },
    { fg: 'halka', on: [...plain, 'widget'], min: MARK, use: "the bowl's ring" },
    { fg: 'su', on: ['cell', 'widget'], min: MARK, use: "a bowl's water with Increase Contrast", modes: ['light high'] },
    { fg: 'gelir', on: ['cell', 'page'], min: MARK, use: 'income dots and bars' },
    { fg: 'gider', on: ['cell', 'page'], min: MARK, use: 'spending dots and bars, never on a grey track' },
    { fg: 'yatirim', on: ['cell', 'page'], min: MARK, use: 'investment dots and bars' },
    { fg: 'yatirim', on: [['systemFill', 'cell']], min: MARK, use: 'the progress bar to the target, on iOS\'s grey track' },
    { fg: 'gol', on: ['cell', 'page', 'sheetPage', 'sheetCell'], min: MARK, use: 'a filled button, a selected chip, a slider' },
];

/** Drawn under the floor on purpose. Printed on every run so nobody forgets them. */
const EXCEPTIONS = [
    { fg: 'sig', on: 'cell', why: "the water in a bowl. The ring carries the shape, a bowl never stands without its number beside it, and Increase Contrast draws it in su" },
    { fg: 'su', on: 'derin', why: 'ripples under water: decoration, no meaning' },
];

/** Drawn by iOS alone, in its own colours: nothing here checks them. */
const NOT_CHECKED = ['tab bar and toolbar labels on glass', 'disabled controls', 'the keyboard, alerts and pickers', 'widgets in tinted, clear and Lock Screen rendering'];

/** The check is broken if one of these passes. */
const KNOWN_BAD = [
    { fg: 'secondaryLabel', on: 'cell', min: TEXT, mode: 'light', what: "iOS's secondary label on white" },
    { fg: 'white', on: 'gol', min: TEXT, mode: 'dark', what: 'white on dark gol' },
    { fg: 'gol', on: 'sig', min: TEXT, mode: 'light', what: 'gol on the sky of a lake' },
    { fg: 'gider', on: 'cell', min: TEXT, mode: 'light', what: 'spending orange as text' },
    { fg: 'sig', on: 'cell', min: MARK, mode: 'light', what: 'sig on white without a ring' },
];

const luminance = (c) => {
    const [r, g, b] = [c.r, c.g, c.b].map((v) => (v / 255 <= 0.03928 ? v / 255 / 12.92 : ((v / 255 + 0.055) / 1.055) ** 2.4));
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
};
const lay = (front, back) => {
    const mix = (k) => Math.round(front[k] * front.a + back[k] * (1 - front.a));
    return { r: mix('r'), g: mix('g'), b: mix('b'), a: 1 };
};
const hex = (c) => `#${[c.r, c.g, c.b].map((n) => n.toString(16).padStart(2, '0')).join('').toUpperCase()}`;
/** `mode` is light, dark, or either with " high" for Increase Contrast, which only some tokens change for. */
function color(name, mode) {
    const found = TOKENS[name] ?? SYSTEM[name] ?? SURFACES[name];
    if (!found) throw new Error(`no colour is called "${name}"`);
    const [base, high] = mode.split(' ');
    return parse((high && found.high?.[base]) || found[base]);
}
function measure(fg, on, mode) {
    const layers = Array.isArray(on) ? on : [on];
    const back = layers.map((n) => color(n, mode)).reduceRight((below, c) => lay(c, below));
    const front = lay(color(fg, mode), back);
    const [a, b] = [luminance(front), luminance(back)];
    return { ratio: (Math.max(a, b) + 0.05) / (Math.min(a, b) + 0.05), front: hex(front), back: hex(back) };
}

const errors = problems();
let count = 0;
for (const mode of ['light', 'dark', 'light high', 'dark high']) {
    console.log(`\n${mode}`);
    for (const p of PAIRS) {
        if (p.modes ? !p.modes.includes(mode) : mode.endsWith('high') && !TOKENS[p.fg]?.high) continue;
        for (const on of p.on) {
            const m = measure(p.fg, on, mode);
            const ok = m.ratio >= p.min;
            const name = `${p.fg} on ${Array.isArray(on) ? on.join(' over ') : on}`;
            count++;
            console.log(`  ${ok ? '✔' : '✖'} ${name.padEnd(36)} ${m.front} / ${m.back}  ${m.ratio.toFixed(2).padStart(5)} ≥ ${p.min}  ${p.use}`);
            if (!ok) errors.push(`${mode}: ${name} is ${m.ratio.toFixed(2)}:1, needs ${p.min}:1 (${p.use})`);
        }
    }
}

console.log('\nUnder the floor on purpose:');
for (const e of EXCEPTIONS) console.log(`  · ${e.fg} on ${e.on}, ${measure(e.fg, e.on, 'light').ratio.toFixed(2)} light, ${measure(e.fg, e.on, 'dark').ratio.toFixed(2)} dark: ${e.why}`);
console.log(`Not checked, drawn by iOS: ${NOT_CHECKED.join('; ')}.`);

for (const k of KNOWN_BAD) {
    const { ratio } = measure(k.fg, k.on, k.mode);
    if (ratio >= k.min) errors.push(`the check is broken: ${k.what} should fail and measures ${ratio.toFixed(2)}:1`);
}

// Colours in the code that this list can't vouch for.
const UNVOUCHED = /\.(secondary|tertiary|quaternary)\b(?!\w|System)|\b(secondary|tertiary|quaternary)Label\b|placeholderText|\b(UI)?Color\((red|hue|white|cgColor|\.sRGB|\.displayP3)\b/;
/** The brand's shapes carry their own colours, so they can be drawn without an asset catalogue. Each must be the token of its name. */
const BRAND = 'Shared/Brand/BrandShapes.swift';
function brandColour(line) {
    const m = /^\s*static let ([a-z]\w*?)(Dark)? = Color\(\.sRGB, red: 0x(\w\w) \/ 255, green: 0x(\w\w) \/ 255, blue: 0x(\w\w) \/ 255\)$/.exec(line);
    return m && TOKENS[m[1]]?.[m[2] ? 'dark' : 'light'].toUpperCase() === `#${m[3]}${m[4]}${m[5]}`.toUpperCase();
}
function swiftFiles(dir) {
    const abs = path.join(ROOT, dir);
    if (!fs.existsSync(abs)) return [];
    return fs.readdirSync(abs, { withFileTypes: true }).flatMap((e) =>
        e.isDirectory() ? swiftFiles(`${dir}/${e.name}`) : e.name.endsWith('.swift') ? [`${dir}/${e.name}`] : []);
}
const files = ['App', 'Shared', 'Widgets'].flatMap(swiftFiles);
for (const f of files) {
    fs.readFileSync(path.join(ROOT, f), 'utf8').split(/\r?\n/).forEach((line, i) => {
        const code = line.replace(/\/\/(?!\s*contrast:).*$/, '');
        const m = code.match(UNVOUCHED);
        if (!m || (f === BRAND && brandColour(line))) return;
        if (!/\/\/\s*contrast:\s*\S/.test(line)) errors.push(`${f}:${i + 1}: "${m[0]}" isn't a checked colour. Use Palette.ikincil or another token, or say why: // contrast: <reason>`);
    });
}

if (errors.length) {
    console.log(`\n${errors.map((e) => `✖ ${e}`).join('\n')}`);
    process.exit(1);
}
console.log(`\n✔ contrast: ${count} pairs pass, ${KNOWN_BAD.length} known bad ones fail, ${files.length} Swift files use checked colours, colour files up to date`);
