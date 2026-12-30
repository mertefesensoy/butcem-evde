#!/usr/bin/env node
/**
 * texts.mjs: the texts in the design briefs, checked and ready to paste.
 *
 *   node scripts/design/texts.mjs                check every table; exit 1 on a problem
 *   node scripts/design/texts.mjs hedef texts    print those pages' texts as JSON for Strings/<area>.json
 *   node scripts/design/texts.mjs --drop-english take the English column out of tables from before ADR-0122
 *
 * Contract
 *   in : every table in docs/design that starts with "| Türkçe |". The app is in Turkish only, so it has one column.
 *   out: errors when a table has an English column, a row is empty, or a forbidden word or sign appears.
 *   Writes only with --drop-english. scripts/strings/build.mjs stays the judge of what is in the app.
 */
import fs from 'node:fs';
import path from 'node:path';
import { ROOT } from './tokens.mjs';

const DIR = path.join(ROOT, 'docs/design');
const DROP = process.argv.includes('--drop-english');
const pages = [...fs.readdirSync(DIR), ...fs.readdirSync(path.join(DIR, 'screens')).map((f) => `screens/${f}`)].filter((f) => f.endsWith('.md')).sort();
const wanted = process.argv.slice(2).filter((a) => !a.startsWith('--'));
const errors = [];
const seen = new Set();
const chosen = {};
const cells = (line) => line.slice(1, -1).split(' | ').map((s) => s.trim());

for (const page of pages) {
    const file = path.join(DIR, page);
    const lines = fs.readFileSync(file, 'utf8').split(/\r?\n/);
    let inside = false, changed = false;
    lines.forEach((line, i) => {
        if (line.startsWith('| Türkçe |')) inside = true;
        else if (!line.startsWith('|')) inside = false;
        if (!inside) return;
        if (DROP && cells(line).length > 1) { lines[i] = `| ${cells(line)[0]} |`; changed = true; }
        else if (DROP && /^\|-+\|-/.test(line)) { lines[i] = '|---|'; changed = true; }
        const [key, ...more] = cells(lines[i]);
        if (key === 'Türkçe' && more.length) errors.push(`${page}: a table with a second language: run node scripts/design/texts.mjs --drop-english`);
        if (key === 'Türkçe' || /^\|-/.test(line)) return;
        if (!key) { errors.push(`${page}: an empty row`); return; }
        if (/!/.test(key)) errors.push(`${page}: "${key}" has an exclamation mark`);
        seen.add(key);
        if (wanted.includes(path.basename(page, '.md'))) chosen[key] = {};
    });
    if (changed) { fs.writeFileSync(file, lines.join('\n')); console.log(`took the English out of docs/design/${page}`); }
}
for (const w of wanted) if (!pages.some((p) => path.basename(p, '.md') === w)) errors.push(`no page is called "${w}"`);

if (errors.length) {
    console.error(errors.map((e) => `✖ ${e}`).join('\n'));
    process.exit(1);
}
if (wanted.length) console.log(JSON.stringify(chosen, null, 2));
else console.log(`✔ texts: ${seen.size} in ${pages.length} pages`);
