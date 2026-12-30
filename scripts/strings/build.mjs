#!/usr/bin/env node
/**
 * build.mjs: builds the String Catalog from the fragments in Strings/.
 *
 *   node scripts/strings/build.mjs                    check: exit 1 if the catalog is out of date or a text is bad
 *   node scripts/strings/build.mjs --write            write Shared/Localizable.xcstrings
 *   node scripts/strings/build.mjs --drop-english     first take the English out of Strings/*.json, then the same as
 *                                                     --write; for fragments from before ADR-0122. Safe to repeat.
 *   node scripts/strings/build.mjs --used <dir>       also check every text the compiler found (*.stringsdata
 *                                                     under <dir>) against the catalog; run by CI after a build
 *
 * Contract
 *   in : Strings/*.json, one file per area, each { "<Turkish text>": {} }.
 *        The key is the text as it is written in Swift, so interpolations are %@, %lld and so on.
 *        The object may hold:
 *          "comment": "..."                          a note for whoever translates
 *          "tr": "..."                               when the key isn't the Turkish text
 *          "tr": { "one": "...", "other": "..." }    plural forms
 *   out: Shared/Localizable.xcstrings, sorted, source language Turkish.
 *   Errors: an English text, anywhere in Strings/ or in a String Catalog (the app is in Turkish only,
 *           ADR-0122); the same key in two files with different text; or placeholders that aren't the key's.
 *   Another language: add its code to LANGUAGES, and to knownRegions in scripts/xcode/project.mjs.
 *   covers: NFR-I18N-001
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const DROP = process.argv.includes('--drop-english');
const WRITE = DROP || process.argv.includes('--write');
const usedAt = process.argv.indexOf('--used');
const OUT = 'Shared/Localizable.xcstrings';
const LANGUAGES = ['tr'];
const FIELDS = ['tr', 'comment'];
const errors = [];

const placeholders = (s) =>
    (s.match(/%(?:\d+\$)?(?:lld|llu|ld|d|@|(?:\.\d+)?f|(?:\.\d+)?lf)/g) || []).map((p) => p.replace(/\d+\$/, '')).sort().join(' ');
const texts = (v) => (typeof v === 'string' ? [v] : Object.values(v));
/** English words that no Turkish text contains. They catch an English text in the place of a Turkish one. */
const ENGLISH = /(?<!\p{L})(the|your|you|with|and|from|this|that|are|settings|save|delete|cancel)(?!\p{L})/iu;
/** One entry without its English. What is only the key again goes too. */
function withoutEnglish(key, value) {
    if (typeof value === 'string') return {};
    const { en, tr, ...rest } = value;
    return { ...(tr !== undefined && tr !== key ? { tr } : {}), ...rest };
}

const entries = new Map();
for (const file of fs.readdirSync(path.join(ROOT, 'Strings')).filter((f) => f.endsWith('.json')).sort()) {
    let fragment;
    try {
        fragment = JSON.parse(fs.readFileSync(path.join(ROOT, 'Strings', file), 'utf8'));
    } catch (e) {
        errors.push(`Strings/${file}: not valid JSON (${e.message})`);
        continue;
    }
    if (DROP) {
        const turkish = Object.fromEntries(Object.entries(fragment).map(([key, value]) => [key, withoutEnglish(key, value)]));
        if (JSON.stringify(turkish) !== JSON.stringify(fragment)) {
            fs.writeFileSync(path.join(ROOT, 'Strings', file), `${JSON.stringify(turkish, null, 2)}\n`);
            console.log(`took the English out of Strings/${file}`);
        }
        fragment = turkish;
    }
    for (const [key, value] of Object.entries(fragment)) {
        const where = `Strings/${file}: "${key}"`;
        if (typeof value === 'string' || 'en' in value) {
            errors.push(`${where} has an English text, and the app is in Turkish only: run node scripts/strings/build.mjs --drop-english`);
            continue;
        }
        for (const field of Object.keys(value)) if (!FIELDS.includes(field)) errors.push(`${where} has an unknown field "${field}"`);
        const entry = { tr: value.tr ?? key, comment: value.comment, file };
        if (texts(entry.tr).some((t) => !t.trim())) { errors.push(`${where} has no text`); continue; }
        for (const t of texts(entry.tr)) {
            if (placeholders(t) !== placeholders(key)) errors.push(`${where}: placeholders differ in "${t}"`);
            if (ENGLISH.test(t)) errors.push(`${where} looks English: "${t}"`);
        }
        const same = entries.get(key);
        if (same && JSON.stringify(same.tr) !== JSON.stringify(entry.tr)) {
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
        localizations: Object.fromEntries(LANGUAGES.map((language) => [language, localization(e[language])])),
    };
}
const catalog = JSON.stringify({ sourceLanguage: 'tr', strings, version: '1.0' }, null, 2) + '\n';

const out = path.join(ROOT, OUT);
const now = fs.existsSync(out) ? fs.readFileSync(out, 'utf8').replace(/\r\n/g, '\n') : '';
if (now !== catalog) {
    if (WRITE) fs.writeFileSync(out, catalog);
    else errors.push(`${OUT} is out of date: run node scripts/strings/build.mjs --write`);
}

// The catalogs that are written by hand: the names and questions iOS shows, and the phrases for Siri.
for (const file of ['App/InfoPlist.xcstrings', 'App/AppShortcuts.xcstrings']) {
    for (const [key, { localizations }] of Object.entries(JSON.parse(fs.readFileSync(path.join(ROOT, file), 'utf8')).strings)) {
        const found = Object.keys(localizations).sort().join(', ');
        if (found !== LANGUAGES.join(', ')) errors.push(`${file}: "${key}" is in ${found}, and the app is in ${LANGUAGES.join(', ')} only`);
    }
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
console.log(`✔ ${entries.size} texts, in Turkish only`);
