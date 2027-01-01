#!/usr/bin/env node
/** draft.mjs: one composition through VectorCraft, for looking at. node scripts/store/art/draft.mjs <name> <captures> <out> */
import fs from 'node:fs';
import { execFileSync } from 'node:child_process';
import { W, H, PITCH } from './kit.mjs';

const [name, captures, out] = process.argv.slice(2);
const CLI = process.env.VECTORCRAFT_CLI ?? 'C:/Program Files/ArtCraft/VectorCraft/vectorcraft-cli.exe';
const svg = (await import(`./${name}.mjs`)).default();
fs.mkdirSync(out, { recursive: true });
for (const c of fs.readdirSync(captures)) fs.copyFileSync(`${captures}/${c}`, `${out}/${c}`);
fs.writeFileSync(`${out}/${name}.svg`, svg);
const panels = Math.round((Number(/width="(\d+)"/.exec(svg)[1]) + 60) / PITCH), strip = panels * PITCH - 60;
const png = (file, rect, scale) => ({ command: 'document.export', params: { path: `${out}/${file}`, format: 'png', rect, scale } });
fs.writeFileSync(`${out}/${name}.json`, JSON.stringify([
    { command: 'document.save', params: { path: `${out}/${name}.vectorcraft` } },
    ...Array.from({ length: panels }, (_, i) => png(`${name}-${i + 1}.png`, [i * PITCH, 0, W, H], 1)),
    png(`${name}-strip.png`, [0, 0, strip, H], 0.3),
]));
const log = execFileSync(CLI, ['run', '--in', `${out}/${name}.svg`, '--commands', `${out}/${name}.json`], { encoding: 'utf8' }).trim().split('\n').map((l) => JSON.parse(l));
const bad = log.filter((r) => r.error || r.result?.warnings?.length);
if (bad.length) { console.log(JSON.stringify(bad).slice(0, 1500)); process.exit(1); }
console.log(`${name}: ${panels} panels`);
