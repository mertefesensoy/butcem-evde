#!/usr/bin/env node
/**
 * small-sizes.mjs: the app icon at 60, 40 and 29 px in its three looks, as one picture to look at.
 *
 *   node scripts/brand/small-sizes.mjs    writes docs/pictures/icon-small-sizes.png
 *
 * Contract
 *   in : brand/png/icon-{light,dark,tinted}.png, the pictures that the app ships.
 *   out: rows light, dark, tinted; in each row 60, 40 and 29 px, first at true size, then the same pixels
 *        five times as large. Each pixel is the average of the area it covers, and the corners are rounded
 *        by 22.5% of the side, close to what iOS does. iOS uses its own filter and lays a tint over the
 *        third look, so this shows whether the shapes survive, not what a phone shows.
 *   No dependencies; Node >= 22.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { draw, readPNG, writePNG } from './raster.mjs';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const OUT = 'docs/pictures/icon-small-sizes.png';
const SIZES = [60, 40, 29], ZOOM = 5, GAP = 20, ROW = SIZES[0] * ZOOM + 2 * GAP;
const LOOKS = [['light', [242, 242, 247]], ['dark', [72, 72, 76]], ['tinted', [72, 72, 76]]];

/** The average colour of each small pixel's area. The icon is square and opaque. */
function shrink({ width, pixels }, size) {
    const small = new Float64Array(size * size * 3), step = width / size;
    const weights = Array.from({ length: size }, (_, at) => {
        const from = at * step, to = from + step, list = [];
        for (let i = Math.floor(from); i < Math.min(width, Math.ceil(to)); i++) list.push([i, (Math.min(to, i + 1) - Math.max(from, i)) / step]);
        return list;
    });
    weights.forEach((rows, y) => weights.forEach((columns, x) => {
        for (const [j, down] of rows) for (const [i, across] of columns) {
            for (let c = 0; c < 3; c++) small[(y * size + x) * 3 + c] += pixels[(j * width + i) * 4 + c] * down * across;
        }
    }));
    return small;
}
/** How much of each pixel lies inside the rounded corners, 0 to 1. */
function corners(size) {
    const r = size * 0.225, k = r * (1 - 0.5523), s = size;
    const path = [['M', r, 0], ['L', s - r, 0], ['C', s - k, 0, s, k, s, r], ['L', s, s - r], ['C', s, s - k, s - k, s, s - r, s],
        ['L', r, s], ['C', k, s, 0, s - k, 0, s - r], ['L', 0, r], ['C', 0, k, k, 0, r, 0], ['Z']];
    const drawn = draw([{ path, fill: '#000000' }], { x: 0, y: 0, width: size, height: size }, size, size);
    return Array.from({ length: size * size }, (_, i) => drawn[i * 4 + 3] / 255);
}

const width = GAP + SIZES.reduce((sum, size) => sum + size * (1 + ZOOM) + 2 * GAP, 0), height = ROW * LOOKS.length;
const pixels = new Uint8Array(width * height * 4).fill(255);
LOOKS.forEach(([look, ground], row) => {
    const put = (x, y, colour) => pixels.set(colour, (y * width + x) * 4);
    for (let y = row * ROW; y < (row + 1) * ROW; y++) for (let x = 0; x < width; x++) put(x, y, ground);
    const icon = readPNG(fs.readFileSync(path.join(ROOT, `brand/png/icon-${look}.png`)));
    let left = GAP;
    for (const size of SIZES) {
        const small = shrink(icon, size), inside = corners(size), top = row * ROW + GAP;
        const at = (x, y) => [0, 1, 2].map((c) => Math.round(small[(y * size + x) * 3 + c] * inside[y * size + x] + ground[c] * (1 - inside[y * size + x])));
        for (let y = 0; y < size; y++) for (let x = 0; x < size; x++) put(left + x, top + y, at(x, y));
        for (let y = 0; y < size * ZOOM; y++) for (let x = 0; x < size * ZOOM; x++) {
            put(left + size + GAP / 2 + x, top + y, at(Math.floor(x / ZOOM), Math.floor(y / ZOOM)));
        }
        left += size * (1 + ZOOM) + 2 * GAP;
    }
});
fs.writeFileSync(path.join(ROOT, OUT), writePNG({ width, height, pixels }));
console.log(`wrote ${OUT}, ${width} by ${height}`);
