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
 *        - a language has a file that the other one lacks;
 *        - a text says "sip" or "şip" for the app, uses a forbidden word (FORBIDDEN), or repeats a word
 *          of the name or subtitle in the keywords, which wastes them;
 *        --final also fails on [PLACEHOLDERS]. Without it they are only counted.
 *        It first checks planted mistakes, so a guard that can't fail is noticed.
 *   covers: FR-SEC-003 (the promises), store pack
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..', 'store');
const FINAL = process.argv.includes('--final');
/** App Store Connect's limits, in characters; keywords are held to 100 bytes, the stricter reading. */
const LIMITS = { 'name.txt': 30, 'subtitle.txt': 30, 'promotional_text.txt': 170, 'keywords.txt': 100, 'description.txt': 4000 };
/** Claims nobody has checked, and advice the app never gives. */
const FORBIDDEN = [/\ben iyi\b/iu, /\bthe best\b/i, /№|\bno\.? ?1\b/i, /garanti/iu, /guarantee/i, /kazandır/iu, /\bget rich\b/i, /ödüllü|award/iu];

function problems(field, text, others = '') {
    const found = [];
    const limit = LIMITS[field];
    const size = field === 'keywords.txt' ? Buffer.byteLength(text) : [...text].length;
    if (!text.trim()) found.push('is empty');
    if (limit && size > limit) found.push(`is ${size} long, the limit is ${limit}`);
    if (limit && field !== 'description.txt' && /\s$/.test(text)) found.push('ends in a space or line break');
    if (/(^|[^\p{L}])(sip|şip)(?!\p{L})/iu.test(text.replaceAll('Şıp', ''))) found.push('writes the name as "sip" or "şip"');
    for (const word of FORBIDDEN) if (word.test(text)) found.push(`says ${word}`);
    if (field === 'keywords.txt') {
        const used = new Set(others.toLocaleLowerCase('tr').match(/\p{L}+/gu) ?? []);
        for (const word of text.toLocaleLowerCase('tr').split(/[,\s]+/)) if (used.has(word)) found.push(`repeats "${word}" from the name or subtitle`);
        if (/,\s/.test(text)) found.push('has a space after a comma');
    }
    return found;
}

const planted = [
    ['name.txt', 'x'.repeat(31)], ['subtitle.txt', ''], ['name.txt', 'Şıp\n'], ['description.txt', 'Welcome to sip.'],
    ['description.txt', 'En iyi bütçe uygulaması'], ['keywords.txt', 'bütçe,gelir', 'Şıp: Bütçe'], ['keywords.txt', 'a, b'],
];
for (const [field, text, others] of planted) {
    if (!problems(field, text, others).length) { console.log(`✖ the check missed a planted mistake in ${field}`); process.exit(1); }
}

const errors = [];
let open = 0, count = 0;
const read = (...p) => fs.readFileSync(path.join(ROOT, ...p), 'utf8').replace(/\r\n/g, '\n');
const languages = fs.readdirSync(path.join(ROOT, 'metadata'));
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
    const twin = file.replace(/\.(tr|en)\.md$/, (_, l) => (l === 'tr' ? '.en.md' : '.tr.md'));
    if (!legal.includes(twin)) errors.push(`legal/${file} has no ${twin}`);
    for (const p of problems(file, read('legal', file))) errors.push(`legal/${file} ${p}`);
    open += (read('legal', file).match(/\[[A-ZÇĞİÖŞÜ -]+\]/g) ?? []).length;
}
if (FINAL && open) errors.push(`${open} [placeholders] still to fill in`);

if (errors.length) { console.log(errors.map((e) => `✖ ${e}`).join('\n')); process.exit(1); }
console.log(`✔ store: ${count} texts in ${languages.length} languages fit; ${planted.length} planted mistakes were found; ${open} placeholders for the owner to fill in`);
