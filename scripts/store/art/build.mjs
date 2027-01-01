#!/usr/bin/env node
/**
 * build.mjs: the App Store pictures, one VectorCraft drawing cropped into six panels.
 *
 *   node scripts/store/art/build.mjs             check what is committed; needs no VectorCraft, so CI runs it
 *   node scripts/store/art/build.mjs --write     draw everything again and check it (Windows, VectorCraft)
 *   node scripts/store/art/build.mjs --rebuild   draw it twice in the work folder; both must equal what is committed
 *
 * Contract
 *   in : rooms.mjs (the drawing), store/captures/*.png (the app's own screens, 1320 x 2868, sample data),
 *        store/numbers.json (every number a person can read in a panel).
 *   out: store/art/rooms.svg                        the one drawing, exactly what VectorCraft opened
 *        store/screenshots/iphone-6.9/1.png to 6.png   1320 x 2868
 *        store/screenshots/iphone-6.3/1.png to 6.png   1206 x 2622
 *        store/art/lock.json                         which drawing and captures the pictures were made from
 *   The check fails when
 *        - a file is missing, left over, or not the one in the lock; the drawing was changed and not drawn again;
 *        - a picture has another size, an alpha channel or text inside its file;
 *        - a caption or a label has less than 4.5:1 against its ground, or anything but one plain ground behind it;
 *        - a caption, a label, a screen, the wallet or the cat comes closer than 84 to a seam or a corner, or a text
 *          leaves its plate;
 *        - a number drawn outside a capture isn't in numbers.json.
 *        --write also reads every number back out of the finished panels (Windows' text recognition, read.ps1) and
 *        compares them with numbers.json, both ways. MoneyCore's StorePictureTests works the same numbers out.
 *        It first checks planted mistakes, so a guard that can't fail is noticed.
 *   Same drawing, same bytes: the time VectorCraft writes into its pictures is taken out. Its own document format isn't
 *   kept: it holds a dated PDF and all captures again, 3.7 MB each time. VectorCraft opens rooms.svg just as well.
 *   VECTORCRAFT_CLI and SIP_STORE_WORK can point elsewhere.
 *
 * The method (one strip, cropped into panels) is from the owner's Valentine Pomodoro repository.
 */
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import zlib from 'node:zlib';
import { createHash } from 'node:crypto';
import { execFile } from 'node:child_process';
import { promisify } from 'node:util';
import { ROOT } from '../../design/tokens.mjs';
import { W, H, PITCH, SAFE, color, captions, labels, kept, shown } from './kit.mjs';
import rooms, { PANELS } from './rooms.mjs';

const run = promisify(execFile);
const WRITE = process.argv.includes('--write'), REBUILD = process.argv.includes('--rebuild');
const CLI = process.env.VECTORCRAFT_CLI ?? 'C:/Program Files/ArtCraft/VectorCraft/vectorcraft-cli.exe';
const WORK = (process.env.SIP_STORE_WORK ?? path.join(os.tmpdir(), 'sip-store')).replace(/\\/g, '/');
/** Apple's two sizes. The 6.3-inch crop keeps the whole width, and is a hair taller than a panel. */
const SIZES = { 'iphone-6.9': [1320, 2868], 'iphone-6.3': [1206, 2622] };
const errors = [];

const sha = (data) => createHash('sha256').update(data).digest('hex');
const at = (...p) => path.join(ROOT, 'store', ...p);
const pictures = Object.keys(SIZES).flatMap((size) => Array.from({ length: PANELS }, (_, i) => `screenshots/${size}/${i + 1}.png`));
const svg = rooms();
const captures = [...new Set(shown.map((s) => s.name))].sort();
const numbers = JSON.parse(fs.readFileSync(at('numbers.json'), 'utf8'));

/* ------------------------------------------------------------------ PNG */

const SIGNATURE = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);
function* chunks(png) {
    if (!png.subarray(0, 8).equals(SIGNATURE)) throw new Error('not a PNG');
    for (let p = 8; p < png.length;) { const size = png.readUInt32BE(p); yield { type: png.toString('latin1', p + 4, p + 8), whole: png.subarray(p, p + 12 + size), data: png.subarray(p + 8, p + 8 + size) }; p += 12 + size; }
}
/** Without the chunks that say when and by whom: only the picture is left, so the same picture is the same file. */
const plain = (png) => Buffer.concat([SIGNATURE, ...[...chunks(png)].filter((c) => !['tEXt', 'zTXt', 'iTXt', 'tIME', 'eXIf'].includes(c.type)).map((c) => c.whole)]);
const head = (png) => { const d = [...chunks(png)][0].data; return { w: d.readUInt32BE(0), h: d.readUInt32BE(4), depth: d[8], kind: d[9], interlaced: d[12] }; };
/** The picture's own pixels, 3 bytes each. Only what this script writes: 8-bit RGB, not interlaced. */
function pixels(png) {
    const { w, h } = head(png), line = w * 3, raw = zlib.inflateSync(Buffer.concat([...chunks(png)].filter((c) => c.type === 'IDAT').map((c) => c.data))), out = Buffer.alloc(line * h);
    for (let y = 0; y < h; y += 1) {
        const filter = raw[y * (line + 1)], from = y * (line + 1) + 1, to = y * line;
        for (let i = 0; i < line; i += 1) {
            const a = i >= 3 ? out[to + i - 3] : 0, b = y ? out[to + i - line] : 0, c = i >= 3 && y ? out[to + i - line - 3] : 0;
            let guess = 0;
            if (filter === 1) guess = a; else if (filter === 2) guess = b; else if (filter === 3) guess = (a + b) >> 1;
            else if (filter === 4) { const p = a + b - c, pa = Math.abs(p - a), pb = Math.abs(p - b), pc = Math.abs(p - c); guess = pa <= pb && pa <= pc ? a : pb <= pc ? b : c; }
            out[to + i] = (raw[from + i] + guess) & 255;
        }
    }
    return { w, h, data: out };
}
function formatProblems(png, [w, h]) {
    const p = head(png), found = [];
    if (p.w !== w || p.h !== h) found.push(`is ${p.w} x ${p.h}, not ${w} x ${h}`);
    if (p.kind !== 2 || p.depth !== 8 || p.interlaced) found.push('is not plain 8-bit RGB without alpha');
    if (sha(plain(png)) !== sha(png)) found.push('has a date or a text inside its file');
    return found;
}

/* ------------------------------------------------------------------ texts on their ground */

const rgb = (hex) => [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16));
const light = (c) => { const [r, g, b] = c.map((v) => (v / 255 <= 0.04045 ? v / 255 / 12.92 : ((v / 255 + 0.055) / 1.055) ** 2.4)); return 0.2126 * r + 0.7152 * g + 0.0722 * b; };
const contrast = (a, b) => { const [x, y] = [light(a), light(b)].sort((p, q) => q - p); return (x + 0.05) / (y + 0.05); };
/** What is wrong with a text in a box of a picture: every pixel has to be its colour, one ground, or a mix of the two. */
function groundProblems({ w, data }, [x0, y0, x1, y1], ink) {
    const count = new Map();
    for (let y = y0; y < y1; y += 1) for (let x = x0; x < x1; x += 1) { const i = (y * w + x) * 3, key = (data[i] << 16) | (data[i + 1] << 8) | data[i + 2]; count.set(key, (count.get(key) ?? 0) + 1); }
    const split = (key) => [key >> 16, (key >> 8) & 255, key & 255], far = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1], a[2] - b[2]);
    const grounds = [...count].map(([key, times]) => [split(key), times]).filter(([c]) => far(c, ink) > 12).sort((a, b) => b[1] - a[1]);
    if (!grounds.length) return { found: ['has no ground'], ratio: 1 };
    const ground = grounds[0][0], way = ink.map((v, i) => v - ground[i]), long = way.reduce((s, v) => s + v * v, 0);
    let strange = 0, inked = 0;
    for (const [key, times] of count) {
        const c = split(key), t = Math.max(0, Math.min(1, c.reduce((s, v, i) => s + (v - ground[i]) * way[i], 0) / long));
        if (far(c, ground.map((v, i) => v + way[i] * t)) > 10) strange += times;
        if (t > 0.9) inked += times;
    }
    const ratio = contrast(ink, ground), found = [], area = (x1 - x0) * (y1 - y0);
    if (ratio < 4.5) found.push(`has ${ratio.toFixed(2)}:1 against its ground`);
    if (strange / area > 0.0005) found.push(`has something else behind it (${strange} pixels)`);
    if (inked / area < 0.02) found.push("isn't there");
    return { found, ratio };
}
/** The box of a line of text: from above its tallest letter to under its deepest, and a margin. */
const boxOf = (t, margin) => [t.x - margin, t.y - t.size * 0.95 - margin / 4, t.x + t.w + margin, t.y + t.size * 0.26 + margin / 4];

/* ------------------------------------------------------------------ places */

function placeProblems(x, y, w, h) {
    const found = [];
    if (x < SAFE) found.push(`is ${Math.round(x)} from the left seam`);
    if (x + w > W - SAFE) found.push(`is ${Math.round(W - x - w)} from the right seam`);
    if (y < SAFE) found.push(`is ${Math.round(y)} from the top`);
    if (y + h > H - SAFE) found.push(`is ${Math.round(H - y - h)} from the bottom`);
    return found;
}
/** A screen that is turned needs more room than its width. */
const turned = ({ x, y, w, h, turn }) => {
    const r = turn * Math.PI / 180, corners = [[0, 0], [w, 0], [0, h], [w, h]].map(([a, b]) => [x + a * Math.cos(r) - b * Math.sin(r), y + a * Math.sin(r) + b * Math.cos(r)]);
    const xs = corners.map((c) => c[0]), ys = corners.map((c) => c[1]), left = Math.min(...xs), top = Math.min(...ys);
    return [left, top, Math.max(...xs) - left, Math.max(...ys) - top];
};

/* ------------------------------------------------------------------ numbers */

/** The groups of digits of a text, without the points and commas inside a number: "+%34,7" is 347, "11/24" is 11 and 24. */
const digits = (text) => text.replace(/(\d)[.,](?=\d)/g, '$1').match(/\d+/g) ?? [];
/** What text recognition saw, put right: a percent sign is often read as 0/0, a zero as the letter O. */
const seen = (word) => digits(word.replace(/^([+-]?)0\/0/, '$1%').replace(/(?<=[\d.,O])O|O(?=[\d.,O])/g, '0'));
/**
 * `readings` are the words of one panel, once for each size it was read at. A number counts as there when one reading
 * has it, and as one too many when two readings agree on it: a single one sometimes splits a number in two.
 */
function numberProblems(expected, readings) {
    const wanted = new Set(Object.values(expected).flatMap(digits)), read = readings.map((words) => new Set(words.flatMap(seen))), found = [];
    for (const number of wanted) if (!read.some((r) => r.has(number))) found.push(`doesn't show ${number}`);
    for (const number of new Set(read.flatMap((r) => [...r]))) if (!wanted.has(number) && read.filter((r) => r.has(number)).length > 1) found.push(`shows ${number}, which numbers.json doesn't have`);
    return found;
}

/* ------------------------------------------------------------------ planted mistakes */

{
    const page = (ground, more = () => null) => { const w = 120, h = 60, data = Buffer.alloc(w * h * 3); for (let y = 0; y < h; y += 1) for (let x = 0; x < w; x += 1) Buffer.from(more(x, y) ?? ground).copy(data, (y * w + x) * 3); return { w, h, data }; };
    const ink = rgb(color('derin')), letters = (x, y) => (x > 20 && x < 60 && y > 20 && y < 40 ? ink : null), all = [0, 0, 120, 60];
    const planted = [
        ['a text on its own colour', groundProblems(page(rgb(color('su')), letters), all, ink).found],
        ['a text over an edge', groundProblems(page(rgb(color('kum')), (x, y) => letters(x, y) ?? (x > 90 ? [200, 60, 20] : null)), all, ink).found],
        ['a text that is missing', groundProblems(page(rgb(color('kum'))), all, ink).found],
        ['a screen at a seam', placeProblems(40, 200, 700, 700)], ['a caption over the seam', placeProblems(104, 200, 1200, 100)],
        ['a wrong number', numberProblems({ a: '214.400 TL' }, [['214.500', 'TL']])], ['a number nobody listed', numberProblems({ a: '4/9' }, [['4/9', '7'], ['4/9', '7'], ['4/9']])],
    ];
    for (const [what, found] of planted) if (!found.length) errors.push(`the check missed a planted mistake: ${what}`);
    const fine = [groundProblems(page(rgb(color('kum')), letters), all, ink).found, placeProblems(104, 200, 1100, 100), numberProblems({ a: '+%34,7', b: '4.250,00 TL' }, [['+0/034,7', '4.250,OO'], ['4.25', '+%34,7']])].flat();
    if (fine.length) errors.push(`the check finds a mistake where none is: ${fine.join(', ')}`);
}

/* ------------------------------------------------------------------ draw */

async function draw(folder) {
    for (const d of ['art', 'captures', ...Object.keys(SIZES).map((s) => `screenshots/${s}`)]) fs.mkdirSync(`${folder}/${d}`, { recursive: true });
    for (const name of captures) fs.copyFileSync(at('captures', `${name}.png`), `${folder}/captures/${name}.png`);
    fs.writeFileSync(`${folder}/art/rooms.svg`, svg);
    const steps = [];
    for (const [size, [w, h]] of Object.entries(SIZES)) {
        const scale = w / W, high = h / scale;
        for (let i = 0; i < PANELS; i += 1) steps.push({ command: 'document.export', params: { path: `${folder}/screenshots/${size}/${i + 1}.png`, format: 'png', rect: [i * PITCH, (H - high) / 2, W, high], scale } });
    }
    fs.writeFileSync(`${folder}/steps.json`, JSON.stringify(steps));
    const { stdout } = await run(CLI, ['run', '--in', `${folder}/art/rooms.svg`, '--commands', `${folder}/steps.json`], { maxBuffer: 1 << 26 });
    const bad = stdout.trim().split('\n').map((l) => JSON.parse(l)).filter((r) => r.error || r.result?.warnings?.length);
    if (bad.length) throw new Error(JSON.stringify(bad).slice(0, 2000));
    for (const file of pictures) fs.writeFileSync(`${folder}/${file}`, plain(fs.readFileSync(`${folder}/${file}`)));
}

/** Reads the numbers of the large panels at three sizes, because no single size reads all of them. */
async function readNumbers() {
    const texts = await Promise.all([1.5, 2, 3].map(async (scale) => JSON.parse((await run('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', path.join(ROOT, 'scripts/store/art/read.ps1'), at('screenshots', 'iphone-6.9'), String(scale)], { maxBuffer: 1 << 26 })).stdout.replace(/^\uFEFF/, ''))));
    let count = 0;
    for (let i = 1; i <= PANELS; i += 1) {
        const readings = texts.map((t) => t.find((f) => f.file === `${i}.png`).words.map((w) => w.text));
        for (const p of numberProblems(numbers[i], readings)) errors.push(`panel ${i} ${p}`);
        count += Object.keys(numbers[i]).length;
    }
    return count;
}

let extra = '';
if (WRITE || REBUILD) fs.rmSync(WORK, { recursive: true, force: true });
if (WRITE) {
    await draw(`${WORK}/a`);
    for (const file of [...pictures, 'art/rooms.svg']) { fs.mkdirSync(path.dirname(at(file)), { recursive: true }); fs.copyFileSync(`${WORK}/a/${file}`, at(file)); }
    const list = (files) => Object.fromEntries(files.map((f) => [f, sha(fs.readFileSync(at(f)))]));
    fs.writeFileSync(at('art', 'lock.json'), `${JSON.stringify({ drawing: sha(svg), captures: list(captures.map((c) => `captures/${c}.png`)), files: list(pictures) }, null, 2)}\n`);
    extra = `; ${await readNumbers()} numbers read back`;
} else if (REBUILD) {
    await Promise.all(['a', 'b'].map((run) => draw(`${WORK}/${run}`)));
    for (const file of pictures) {
        const [a, b] = ['a', 'b'].map((r) => sha(fs.readFileSync(`${WORK}/${r}/${file}`)));
        if (a !== b) errors.push(`${file} is different every time`);
        if (a !== sha(fs.readFileSync(at(file)))) errors.push(`${file} isn't what the drawing gives now`);
    }
    extra = '; drawn twice again with the same bytes';
}

/* ------------------------------------------------------------------ check */

const lock = JSON.parse(fs.readFileSync(at('art', 'lock.json'), 'utf8'));
const text = (file) => fs.readFileSync(file, 'utf8').replace(/\r\n/g, '\n');
if (lock.drawing !== sha(svg) || text(at('art', 'rooms.svg')) !== svg) errors.push('the drawing was changed: run build.mjs --write');
const locked = { ...lock.captures, ...lock.files };
for (const file of [...captures.map((c) => `captures/${c}.png`), ...pictures]) {
    if (!fs.existsSync(at(file))) errors.push(`${file} is missing`);
    else if (locked[file] !== sha(fs.readFileSync(at(file)))) errors.push(`${file} isn't the one in the lock`);
}
const files = (folder) => fs.readdirSync(at(folder), { recursive: true, withFileTypes: true }).filter((f) => f.isFile()).map((f) => path.relative(at(), path.join(f.parentPath, f.name)).replace(/\\/g, '/'));
for (const file of [...files('screenshots'), ...files('captures')]) if (!locked[file]) errors.push(`${file} is left over`);

for (const t of [...captions, ...labels]) for (const p of placeProblems(t.x, t.y - t.size * 0.8, t.w, t.size)) errors.push(`panel ${t.panel + 1}: "${t.text}" ${p}`);
for (const t of labels) {
    if (t.w > t.plate - 2 * 12) errors.push(`panel ${t.panel + 1}: "${t.text}" leaves its plate`);
    for (const word of t.text.split(' ')) if (/\d/.test(word) && !Object.values(numbers[t.panel + 1]).includes(word)) errors.push(`panel ${t.panel + 1}: "${word}" in "${t.text}" isn't in numbers.json`);
}
for (const s of shown) for (const p of placeProblems(...turned(s))) errors.push(`panel ${s.panel + 1}: the screen ${s.name} ${p}`);
for (const k of kept) for (const p of placeProblems(k.x, k.y, k.w, k.h)) errors.push(`panel ${k.panel + 1}: the ${k.name} ${p}`);

let lowest = Infinity;
if (!errors.length) {
    for (const [size, format] of Object.entries(SIZES)) {
        const k = format[0] / W, shift = (format[1] / k - H) / 2;
        for (let i = 0; i < PANELS; i += 1) {
            const file = `screenshots/${size}/${i + 1}.png`, png = fs.readFileSync(at(file)), wrong = formatProblems(png, format);
            errors.push(...wrong.map((p) => `${file} ${p}`));
            if (wrong.length) continue;
            const picture = pixels(png);
            for (const [t, margin] of [...captions.map((c) => [c, 20]), ...labels.map((l) => [l, 4])]) {
                if (t.panel !== i) continue;
                const [x0, y0, x1, y1] = boxOf(t, margin), box = [x0 * k, (y0 + shift) * k, x1 * k, (y1 + shift) * k].map(Math.round);
                const { found, ratio } = groundProblems(picture, box, rgb(color(t.c)));
                lowest = Math.min(lowest, ratio);
                errors.push(...found.map((p) => `${file}: "${t.text}" ${p}`));
            }
        }
    }
}

if (errors.length) { console.log(errors.map((e) => `✖ ${e}`).join('\n')); process.exit(1); }
console.log(`✔ store pictures: ${pictures.length} files in ${Object.keys(SIZES).length} sizes, ${captions.length + labels.length} texts at ${lowest.toFixed(1)}:1 or better, ${shown.length + kept.length} things clear of the seams${extra}`);
