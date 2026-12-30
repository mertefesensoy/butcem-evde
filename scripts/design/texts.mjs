#!/usr/bin/env node
/**
 * texts.mjs: the texts in the design briefs, checked and ready to paste.
 *
 *   node scripts/design/texts.mjs                check every table; exit 1 on a problem
 *   node scripts/design/texts.mjs hedef texts    print those pages' texts as JSON for Strings/<area>.json
 *
 * Contract
 *   in : every table in docs/design that starts with "| Türkçe | English |", and Strings/*.json.
 *        "one: … / other: …" in the English column is a plural.
 *   out: errors when a key has two different English texts, in the briefs or in Strings/, when the
 *        placeholders of the two languages differ, or when a forbidden word appears.
 *   Read only. scripts/strings/build.mjs stays the judge of what is in the app.
 */
import fs from 'node:fs';
import path from 'node:path';
import { ROOT } from './tokens.mjs';

const DIR = path.join(ROOT, 'docs/design');
const pages = [...fs.readdirSync(DIR), ...fs.readdirSync(path.join(DIR, 'screens')).map((f) => `screens/${f}`)].filter((f) => f.endsWith('.md')).sort();
const wanted = process.argv.slice(2);
const errors = [];
const seen = new Map(); // key → { en, page }
const chosen = {};

const placeholders = (s) => (s.match(/%(?:\d+\$)?(?:lld|@)/g) ?? []).map((p) => p.replace(/\d+\$/, '')).sort().join(' ');
function english(text) {
    const m = /^one: (.+) \/ other: (.+)$/.exec(text);
    return m ? { one: m[1], other: m[2] } : text;
}
function note(key, en, page) {
    const same = seen.get(key);
    if (same && JSON.stringify(same.en) !== JSON.stringify(en)) errors.push(`${page}: "${key}" is ${JSON.stringify(en)} here and ${JSON.stringify(same.en)} in ${same.page}`);
    if (!same) seen.set(key, { en, page });
}

for (const page of pages) {
    const lines = fs.readFileSync(path.join(DIR, page), 'utf8').split(/\r?\n/);
    let inside = false;
    for (const line of lines) {
        if (line === '| Türkçe | English |') { inside = true; continue; }
        if (!line.startsWith('|')) { inside = false; continue; }
        if (!inside || /^\|-/.test(line)) continue;
        const [key, text] = line.slice(1, -1).split(' | ').map((s) => s.trim());
        if (!key || !text) { errors.push(`${page}: a row without both languages: ${line}`); continue; }
        const en = english(text);
        for (const t of typeof en === 'string' ? [en] : Object.values(en)) {
            if (placeholders(t) !== placeholders(key)) errors.push(`${page}: placeholders differ in "${key}"`);
            if (/\b(sip|Sip)\b/.test(t)) errors.push(`${page}: "${t}" writes the name without its dots`);
        }
        if (/\b(sip|Sip)\b|(?<!\p{L})şip(?!\p{L})/u.test(key)) errors.push(`${page}: "${key}" writes the name wrongly`);
        if (/!/.test(key + text)) errors.push(`${page}: "${key}" has an exclamation mark`);
        note(key, en, page);
        if (wanted.includes(path.basename(page, '.md'))) chosen[key] = typeof en === 'string' ? en : { en };
    }
}
for (const f of fs.readdirSync(path.join(ROOT, 'Strings')).filter((n) => n.endsWith('.json'))) {
    for (const [key, value] of Object.entries(JSON.parse(fs.readFileSync(path.join(ROOT, 'Strings', f), 'utf8')))) {
        if (seen.has(key)) note(key, typeof value === 'string' ? value : value.en, `Strings/${f}`);
    }
}
for (const w of wanted) if (!pages.some((p) => path.basename(p, '.md') === w)) errors.push(`no page is called "${w}"`);

if (errors.length) {
    console.error(errors.map((e) => `✖ ${e}`).join('\n'));
    process.exit(1);
}
if (wanted.length) console.log(JSON.stringify(chosen, null, 2));
else console.log(`✔ texts: ${seen.size} in ${pages.length} pages, no key with two meanings`);
