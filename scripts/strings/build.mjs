#!/usr/bin/env node
/**
 * build.mjs: builds the String Catalog from the fragments in Strings/.
 *
 *   node scripts/strings/build.mjs                    check: exit 1 if the catalog is out of date or a text is bad
 *   node scripts/strings/build.mjs --write            write Shared/Localizable.xcstrings
 *   node scripts/strings/build.mjs --used <dir>       also check every text the compiler found (*.stringsdata
 *                                                     under <dir>) against the catalog; run by CI after a build
 *
 * Contract
 *   in : Strings/*.json, one file per area, each { "<Turkish text>": "<English text>" }.
 *        The key is the text as it is written in Swift, so interpolations are %@, %lld and so on.
 *        A value may be an object instead of a string:
 *          { "en": "...", "comment": "..." }                          a note for whoever translates
 *          { "tr": "...", "en": "..." }                               when the key isn't the Turkish text
 *          { "tr": { "one": "...", "other": "..." }, "en": { ... } }  plural forms
 *   out: Shared/Localizable.xcstrings, sorted, source language Turkish.
 *   Errors: a text missing either language, the same key in two files with different text, or
 *           different placeholders in the two languages.
 *   covers: NFR-I18N-001
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const WRITE = process.argv.includes('--write');
const usedAt = process.argv.indexOf('--used');
const OUT = 'Shared/Localizable.xcstrings';
const errors = [];

const placeholders = (s) =>
    (s.match(/%(?:\d+\$)?(?:lld|llu|ld|d|@|(?:\.\d+)?f|(?:\.\d+)?lf)/g) || []).map((p) => p.replace(/\d+\$/, '')).sort().join(' ');
const texts = (v) => (typeof v === 'string' ? [v] : Object.values(v));

const entries = new Map();
for (const file of fs.readdirSync(path.join(ROOT, 'Strings')).filter((f) => f.endsWith('.json')).sort()) {
    let fragment;
    try {
        fragment = JSON.parse(fs.readFileSync(path.join(ROOT, 'Strings', file), 'utf8'));
    } catch (e) {
        errors.push(`Strings/${file}: not valid JSON (${e.message})`);
        continue;
    }
    for (const [key, value] of Object.entries(fragment)) {
        const v = typeof value === 'string' ? { en: value } : value;
        const entry = { tr: v.tr ?? key, en: v.en, comment: v.comment, file };
        const where = `Strings/${file}: "${key}"`;
        if (!entry.en || texts(entry.en).some((t) => !t.trim())) { errors.push(`${where} has no English`); continue; }
        if (texts(entry.tr).some((t) => !t.trim())) { errors.push(`${where} has no Turkish`); continue; }
        for (const t of [...texts(entry.tr), ...texts(entry.en)]) {
            if (placeholders(t) !== placeholders(key)) errors.push(`${where}: placeholders differ in "${t}"`);
        }
        const same = entries.get(key);
        if (same && JSON.stringify([same.tr, same.en]) !== JSON.stringify([entry.tr, entry.en])) {
            errors.push(`${where} also has another text in Strings/${same.file}`);
        }
        if (!same) entries.set(key, entry);
    }
}

const unit = (value) => ({ stringUnit: { state: 'translated', value } });
const localization = (v) =>
    typeof v === 'string' ? unit(v) : { variations: { plural: Object.fromEntries(Object.entries(v).map(([k, t]) => [k, unit(t)])) } };
const strings = {};
for (const key of [...entries.keys()].sort((a, b) => (a < b ? -1 : 1))) {
    const e = entries.get(key);
    strings[key] = {
        ...(e.comment ? { comment: e.comment } : {}),
        extractionState: 'manual',
        localizations: { en: localization(e.en), tr: localization(e.tr) },
    };
}
const catalog = JSON.stringify({ sourceLanguage: 'tr', strings, version: '1.0' }, null, 2) + '\n';

const out = path.join(ROOT, OUT);
const now = fs.existsSync(out) ? fs.readFileSync(out, 'utf8').replace(/\r\n/g, '\n') : '';
if (now !== catalog) {
    if (WRITE) fs.writeFileSync(out, catalog);
    else errors.push(`${OUT} is out of date: run node scripts/strings/build.mjs --write`);
}

if (usedAt > 0) {
    // The compiler writes one .stringsdata file per Swift file: { tables: { Localizable: [{ key }] } }.
    const used = new Map();
    const walk = (dir) => {
        for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
            const p = path.join(dir, e.name);
            if (e.isDirectory()) walk(p);
            else if (e.name.endsWith('.stringsdata')) {
                const data = JSON.parse(fs.readFileSync(p, 'utf8'));
                for (const item of data.tables?.Localizable ?? []) if (item.key.trim()) used.set(item.key, path.basename(data.source ?? p));
            }
        }
    };
    walk(process.argv[usedAt + 1]);
    if (!used.size) errors.push(`no text found under ${process.argv[usedAt + 1]}: the build wrote no .stringsdata there, so nothing was checked`);
    for (const [key, source] of used) if (!entries.has(key)) errors.push(`${source}: "${key}" is on screen but in no Strings/ file`);
    const idle = [...entries.keys()].filter((k) => !used.has(k));
    console.log(`${used.size} texts found by the compiler; ${idle.length} in Strings/ that it did not see (built at run time, or unused)`);
    for (const k of idle) console.log(`  · ${k}`);
}

if (errors.length) {
    console.log(errors.map((e) => `✖ ${e}`).join('\n'));
    process.exit(1);
}
console.log(`✔ ${entries.size} texts in Turkish and English`);
