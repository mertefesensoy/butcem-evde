/**
 * kit.mjs: the parts every store picture is made of, as SVG text for VectorCraft.
 *
 * One strip holds all panels side by side, 1320 x 2868 each, with the store's gap of 60 between them, so that a
 * line that runs across a seam still meets itself. Colours are the names of tokens (scripts/design/tokens.mjs),
 * light values, and white: nothing here invents a colour. Nothing has a gradient, a blur or a shadow.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { TOKENS } from '../../design/tokens.mjs';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const LETTERS = JSON.parse(fs.readFileSync(path.join(HERE, 'letters.json'), 'utf8'));

export const W = 1320, H = 2868, GAP = 60, PITCH = W + GAP;
/** What a panel may lose at a corner, which the store rounds, and at a seam. */
export const SAFE = 84;
/** A capture is 1320 x 2868, like a panel. */
export const RATIO = H / W;
/** The one line weight of things in the world, and the phone's. */
export const LINE = 15, FRAME = 24;

export const n = (v) => String(Math.round(v * 100) / 100 + 0);
export const color = (name) => {
    if (name === 'none' || name === 'white') return name === 'none' ? 'none' : '#FFFFFF';
    if (!TOKENS[name]) throw new Error(`no colour is called "${name}"`);
    return TOKENS[name].light;
};

export const fill = (d, c, more = '') => `<path d="${d}" fill="${color(c)}"${more}/>`;
export const line = (d, c = 'derin', w = LINE, more = '') => `<path d="${d}" fill="none" stroke="${color(c)}" stroke-width="${n(w)}" stroke-linecap="round" stroke-linejoin="round"${more}/>`;
export const drawn = (d, c = 'white', w = LINE, edge = 'derin') => `<path d="${d}" fill="${color(c)}" stroke="${color(edge)}" stroke-width="${n(w)}" stroke-linecap="round" stroke-linejoin="round"/>`;
export const dot = (x, y, r, c = 'derin') => `<circle cx="${n(x)}" cy="${n(y)}" r="${n(r)}" fill="${color(c)}"/>`;
export const rect = (x, y, w, h, c, r = 0) => `<rect x="${n(x)}" y="${n(y)}" width="${n(w)}" height="${n(h)}"${r ? ` rx="${n(r)}"` : ''} fill="${color(c)}"/>`;
export const box = (x, y, w, h, c = 'white', r = 10, lw = LINE, edge = 'derin') => `<rect x="${n(x)}" y="${n(y)}" width="${n(w)}" height="${n(h)}" rx="${n(r)}" fill="${color(c)}" stroke="${color(edge)}" stroke-width="${n(lw)}" stroke-linejoin="round"/>`;
export const group = (art, { x = 0, y = 0, turn = 0, size = 1, sx = 1 } = {}) => `<g transform="translate(${n(x)} ${n(y)})${turn ? ` rotate(${n(turn)})` : ''}${size !== 1 || sx !== 1 ? ` scale(${+(size * sx).toFixed(4)} ${+size.toFixed(4)})` : ''}">${art}</g>`;

let here = 0;
/** Draws one panel in its own coordinates, 0 to 1320, and moves it to its place in the strip. */
export const inPanel = (i, make) => { here = i; return group(make(), { x: i * PITCH }); };

/* ---------------------------------------------------------------- letters */

/** Width of a text in Gabarito, with its kerning. */
export function width(text, size, weight = 600) {
    const { letters, pairs } = LETTERS.weights[weight];
    let w = 0;
    [...text].forEach((c, i, all) => {
        if (!letters[c]) throw new Error(`"${c}" isn't in letters.json`);
        w += letters[c][0] + (pairs[c + (all[i + 1] ?? '')] ?? 0);
    });
    return w * size / 1000;
}
/** A text as outlines; y is the baseline. */
export function text(value, x, y, size, c = 'derin', { weight = 600, anchor = 'start' } = {}) {
    const { letters, pairs } = LETTERS.weights[weight];
    const s = size / 1000;
    let at = x - { start: 0, middle: 0.5, end: 1 }[anchor] * width(value, size, weight);
    return [...value].map((l, i, all) => {
        const out = letters[l][1] ? `<path transform="translate(${n(at)} ${n(y)}) scale(${s})" d="${letters[l][1]}" fill="${color(c)}"/>` : '';
        at += (letters[l][0] + (pairs[l + (all[i + 1] ?? '')] ?? 0)) * s;
        return out;
    }).join('');
}

/** Every caption of a strip, kept so that the check can measure it. */
export const captions = [];
/** A headline of two lines and one line under it, at the same place in every panel. */
export function caption(head, sub, c = 'derin', { x = 104, top = 290, size = 144, subSize = 64 } = {}) {
    const lines = head.split('|').map((l, i) => ({ text: l, y: top + i * size * 1.03, size, weight: 600 }));
    lines.push({ text: sub, y: lines.at(-1).y + subSize * 1.66, size: subSize, weight: 500 });
    captions.push(...lines.map((l) => ({ ...l, panel: here, x, c, w: width(l.text, l.size, l.weight) })));
    return lines.map((l) => text(l.text, x, l.y, l.size, c, { weight: l.weight })).join('');
}
/** Numbers written outside a capture, on a plate `plate` wide, kept so that the check can compare them with the sample. */
export const labels = [];
export function label(value, x, y, size, plate, c = 'derin') {
    labels.push({ text: value, panel: here, x: x - width(value, size) / 2, y, size, c, w: width(value, size), plate });
    return text(value, x, y, size, c, { anchor: 'middle' });
}
/** Things a person should see whole, as boxes: the check keeps them away from seams and corners. */
export const kept = [];
export const keep = (name, x, y, w, h, art) => { kept.push({ name, panel: here, x, y, w, h }); return art; };

/* ---------------------------------------------------------------- the app */

let clips = 0;
export const shown = [];
/** A capture inside a shape: `window` is the part of the capture that is used, in its own pixels. */
export function screen(name, x, y, w, { window: [wx, wy, ww, wh] = [0, 0, W, H], r = 0.14 * w, edge = 'derin', frame = FRAME, turn = 0, path: shape } = {}) {
    const k = w / ww, h = wh * k;
    const id = `k${clips += 1}`;
    shown.push({ name, panel: here, x, y, w, h, window: [wx, wy, ww, wh], turn });
    const outline = shape ? shape(w, h) : null;
    const form = (more) => (outline ? `<path d="${outline}"${more}/>` : `<rect x="0" y="0" width="${n(w)}" height="${n(h)}" rx="${n(r)}"${more}/>`);
    return group(`<clipPath id="${id}">${form('')}</clipPath>`
        + (frame ? form(` fill="${color(edge)}" stroke="${color(edge)}" stroke-width="${n(frame * 2)}" stroke-linejoin="round"`) : '')
        + `<g clip-path="url(#${id})"><image href="../captures/${name}.png" x="${n(-wx * k)}" y="${n(-wy * k)}" width="${n(W * k)}" height="${n(H * k)}"/></g>`, { x, y, turn });
}

/* ---------------------------------------------------------------- water and land */

/** The icon's column, its foot at (x, y) on the surface. `k` is the size: 1 is a column 100 wide at the neck. */
export const column = (x, y, k = 1, c = 'derin') => group(`<path d="M-45 -175A45 45 0 0 1 45 -175C45 -84 76 2 249 2H-249C-76 2 -45 -84 -45 -175Z" fill="${color(c)}"/>`, { x, y, size: k });
/** Rings where the bead fell: flat ellipses that grow thinner outwards. */
export const rings = (x, y, radii, c = 'su', flat = 0.15, w = 18) => radii.map((r, i) => `<ellipse cx="${n(x)}" cy="${n(y)}" rx="${n(r)}" ry="${n(r * flat)}" fill="none" stroke="${color(c)}" stroke-width="${n(Math.max(7, w - i * 2))}"/>`).join('');
/** Hills of the far bank between two x, standing on y. */
export function hills(from, to, y, high, seed = [0.62, 1, 0.7, 0.86, 0.55, 0.94, 0.66, 0.8], step = 620) {
    let d = `M${n(from)} ${n(y + 30)}V${n(y - high * seed[0] * 0.4)}`, i = 0;
    for (let x = from; x < to; x += step, i += 1) {
        const h = high * seed[i % seed.length], next = Math.min(to, x + step);
        d += `C${n(x + step * 0.25)} ${n(y - h * 1.25)} ${n(x + step * 0.62)} ${n(y - h * 1.3)} ${n(next)} ${n(y - high * 0.3)}`;
    }
    return `${d}V${n(y + 30)}Z`;
}

/* ---------------------------------------------------------------- things */

/** The wallet of the app icon, in its own colours. Its middle is (0, 0), its leather 48 units wide. */
export const wallet = (x, y, k, turn = -8) => group(`<g transform="translate(-24 -18)" stroke="${color('derin')}" stroke-width="2.4" stroke-linejoin="round"><rect x="9" y="-10" width="31" height="24" rx="2.5" fill="${color('su')}" transform="rotate(-9 24 0)"/><circle cx="22.5" cy="-3.2" r="3.6" fill="#FFFFFF" stroke="none"/><rect width="48" height="36" rx="7" fill="#FFFFFF"/><path d="M48 12H38a7 7 0 0 0 0 14h10z" fill="${color('sig')}"/><circle cx="38.6" cy="19" r="2.3" fill="${color('derin')}" stroke="none"/><path d="M14.5 8v20.5c7 0 11-4 11-10.5M8.5 18.2l13-5.4M8.5 24l13-5.4" fill="none" stroke="${color('derin')}" stroke-width="3.6" stroke-linecap="round"/></g>`, { x, y, size: k, turn });

/** The house of the app's scenes, drawn larger. Its foot is at y = 0, its middle at x = 0; 620 wide with the roof. */
export const house = (x, y, k = 1, { lit = false } = {}) => group(
    box(120, -560, 76, 190, 'white', 6)
    + box(104, -584, 108, 40, 'su', 8)
    + drawn('M-240 -330H240V0H-240Z')
    + drawn('M-310 -296L-18 -540Q0 -554 18 -540L310 -296Q322 -284 304 -284H-304Q-322 -284 -310 -296Z', 'su')
    + line('M-150 -350h58M-34 -350h68M92 -350h58M-82 -412h58M34 -412h58', 'derin', 9)
    + box(-180, -226, 150, 140, lit ? 'kum' : 'sig', 10) + line('M-105 -226v140M-180 -156h150', 'derin', 9)
    + box(-196, -92, 182, 24, 'white', 8)
    + drawn('M40 0V-150A68 68 0 0 1 176 -150V0Z', 'su') + line('M108 -218V0', 'derin', 7) + dot(132, -96, 11, 'kum')
    + box(20, -12, 176, 26, 'white', 8), { x, y, size: k });

/** A jetty: planks from x to x + w at y, and posts down to `deep`. */
export const jetty = (x, y, w, deep, posts = 3) => Array.from({ length: posts }, (_, i) => box(x + 40 + i * (w - 120) / Math.max(1, posts - 1), y - (i === posts - 1 ? 96 : 0), 42, deep + (i === posts - 1 ? 96 : 0), 'white', 8)).join('')
    + box(x, y, w, 50, 'white', 10) + Array.from({ length: Math.floor(w / 110) }, (_, i) => line(`M${n(x + 86 + i * 110)} ${n(y + 12)}v26`, 'derin', 8)).join('');

/** The bowl gauge: a dark ring with water up to `part` of its inside (0 to 1). */
export function bowl(x, y, r, part, water = 'sig', ring = 'halka', inside = 'white') {
    const ringW = r * 0.16, inner = r - ringW, top = inner - 2 * inner * part, half = Math.sqrt(Math.max(0, inner * inner - top * top));
    const d = `M${n(-half)} ${n(top)}A${n(inner)} ${n(inner)} 0 ${part > 0.5 ? 1 : 0} 0 ${n(half)} ${n(top)}Z`;
    return group(dot(0, 0, r, ring) + dot(0, 0, inner, inside) + fill(d, water), { x, y });
}

/** A smooth line through points (Catmull-Rom, as cubic curves). */
export function flow(points) {
    const at = (i) => points[Math.max(0, Math.min(points.length - 1, i))];
    return points.slice(1).map((p, i) => {
        const [a, b, c, d] = [at(i - 1), at(i), p, at(i + 2)];
        return `C${n(b[0] + (c[0] - a[0]) / 6)} ${n(b[1] + (c[1] - a[1]) / 6)} ${n(c[0] - (d[0] - b[0]) / 6)} ${n(c[1] - (d[1] - b[1]) / 6)} ${n(c[0])} ${n(c[1])}`;
    }).join('');
}

/** The whole strip. What lies outside an artboard is still drawn: the 6.3-inch crop is a hair taller than a panel. */
export const strip = (panels, art) => {
    const w = panels * PITCH - GAP;
    return `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${H}" viewBox="0 0 ${w} ${H}">${art}</svg>\n`;
};
export const reset = () => { captions.length = 0; labels.length = 0; kept.length = 0; shown.length = 0; clips = 0; };
