#!/usr/bin/env node
/**
 * check.mjs: the store texts fit App Store Connect and keep the app's promises.
 *
 *   node scripts/store/check.mjs [--final]
 *
 * Contract
 *   in : store/metadata/<language>/*.txt and store/legal/*.md.
 *   out: one line per problem, exit 1 if there is any.
 *        - a field is missing, empty, longer than App Store Connect allows, or ends in a line break it
 *          would count (name, subtitle, keywords, promotional text);
 *        - there is a text in another language: the app is in Turkish only (ADR-0122);
 *        - the name or the subtitle isn't the one the owner wrote (ADR-0120);
 *        - a text uses the old name or a wrong spelling of the new one, uses a forbidden word (FORBIDDEN),
 *          or repeats a word of the name or subtitle in the keywords, which wastes them;
 *        --final also fails on [PLACEHOLDERS]. Without it they are only counted.
 *        It first checks planted mistakes, so a guard that can't fail is noticed.
 *   covers: FR-SEC-003 (the promises), store pack
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { NAME, wrongNames } from '../brand/name.mjs';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..', 'store');
const FINAL = process.argv.includes('--final');
/** App Store Connect's limits, in characters; keywords are held to 100 bytes, the stricter reading. */
const LIMITS = { 'name.txt': 30, 'subtitle.txt': 30, 'promotional_text.txt': 170, 'keywords.txt': 100, 'description.txt': 4000 };
/** The owner's own words, to the letter. */
const FIXED = { 'name.txt': NAME, 'subtitle.txt': 'Gelir, gider, yatırım, hedef' };
const LANGUAGES = ['tr'];
/** Claims nobody has checked, and advice the app never gives. */
const FORBIDDEN = [/\ben iyi\b/iu, /\bthe best\b/i, /№|\bno\.? ?1\b/i, /garanti/iu, /guarantee/i, /kazandır/iu, /\bget rich\b/i, /ödüllü|award/iu];

function problems(field, text, others = '') {
    const found = [];
    const limit = LIMITS[field];
    const size = field === 'keywords.txt' ? Buffer.byteLength(text) : [...text].length;
    if (!text.trim()) found.push('is empty');
    if (limit && size > limit) found.push(`is ${size} long, the limit is ${limit}`);
    if (limit && field !== 'description.txt' && /\s$/.test(text)) found.push('ends in a space or line break');
    if (FIXED[field] && text.trim() !== FIXED[field]) found.push(`isn't "${FIXED[field]}"`);
    for (const name of wrongNames(text)) found.push(`writes the name as "${name}"`);
    for (const word of FORBIDDEN) if (word.test(text)) found.push(`says ${word}`);
    if (field === 'keywords.txt') {
        const used = new Set(others.toLocaleLowerCase('tr').match(/\p{L}+/gu) ?? []);
        for (const word of text.toLocaleLowerCase('tr').split(/[,\s]+/)) if (used.has(word)) found.push(`repeats "${word}" from the name or subtitle`);
        if (/,\s/.test(text)) found.push('has a space after a comma');
    }
    return found;
}

const planted = [
    ['promotional_text.txt', 'x'.repeat(171)], ['subtitle.txt', ''], ['name.txt', `${NAME}\n`], ['name.txt', `${NAME}: Bütçe`],
    ['subtitle.txt', 'Hedefine damla damla'], ['description.txt', 'Şıp bir defterdir.'], ['description.txt', 'Butcem Evde bir defterdir.'],
    ['description.txt', 'En iyi bütçe uygulaması'], ['keywords.txt', 'taksit,gelir', 'Gelir, gider'], ['keywords.txt', 'a, b'],
];
for (const [field, text, others] of planted) {
    if (!problems(field, text, others).length) { console.log(`✖ the check missed a planted mistake in ${field}`); process.exit(1); }
}

const errors = [];
let open = 0, count = 0;
const read = (...p) => fs.readFileSync(path.join(ROOT, ...p), 'utf8').replace(/\r\n/g, '\n');
const languages = fs.readdirSync(path.join(ROOT, 'metadata'));
if (languages.join() !== LANGUAGES.join()) errors.push(`metadata/ holds ${languages.join(', ')}, and the app is in ${LANGUAGES.join(', ')} only`);
for (const language of languages) {
    const files = fs.readdirSync(path.join(ROOT, 'metadata', language));
    for (const field of Object.keys(LIMITS)) if (!files.includes(field)) errors.push(`${language}/${field} is missing`);
    for (const field of files) {
        count += 1;
        const others = field === 'keywords.txt' ? `${read('metadata', language, 'name.txt')} ${read('metadata', language, 'subtitle.txt')}` : '';
        for (const p of problems(field, read('metadata', language, field), others)) errors.push(`${language}/${field} ${p}`);
        open += (read('metadata', language, field).match(/\[[^\]]+\]/g) ?? []).length;
    }
}
const legal = fs.readdirSync(path.join(ROOT, 'legal'));
for (const file of legal) {
    count += 1;
    if (!LANGUAGES.some((language) => file.endsWith(`.${language}.md`))) errors.push(`legal/${file} is in another language than the app`);
    for (const p of problems(file, read('legal', file))) errors.push(`legal/${file} ${p}`);
    open += (read('legal', file).match(/\[[A-ZÇĞİÖŞÜ -]+\]/g) ?? []).length;
}
if (FINAL && open) errors.push(`${open} [placeholders] still to fill in`);

if (errors.length) { console.log(errors.map((e) => `✖ ${e}`).join('\n')); process.exit(1); }
console.log(`✔ store: ${count} Turkish texts fit; ${planted.length} planted mistakes were found; ${open} placeholders for the owner to fill in`);
