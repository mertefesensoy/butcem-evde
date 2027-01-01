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
 *        - a text in SUBMIT.md, the sheet the owner pastes from, isn't the one in metadata/ or review-notes.md, or the
 *          notes are longer than 4000 bytes;
 *        --final also fails on [PLACEHOLDERS], on the word "Taslak" (draft), and when a text in legal/ doesn't name
 *        the support address, or the policy its publisher and its date. CI runs it with --final.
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

/** What a text in legal/ still lacks before it can be published. */
function unfinished(file, text) {
    const found = (text.match(/\[[A-ZÇĞİÖŞÜ -]+\]/g) ?? []).map((gap) => `still has ${gap}`);
    if (/\btaslak\b/iu.test(text)) found.push('still says that it is a draft');
    if (!/[\w.+-]+@[\w-]+\.\w+/.test(text)) found.push('names no support address');
    if (file.startsWith('privacy') && !/^Yürürlük tarihi: \d{1,2} \p{L}+ 20\d\d · Yayımlayan: \p{Lu}.+$/mu.test(text)) found.push('has no date and publisher');
    return found;
}
for (const text of ['**Taslak.** a@b.example', 'Yaz: [DESTEK E-POSTASI] a@b.example', 'Bize yaz.', 'Yürürlük tarihi: · Yayımlayan: a@b.example']) {
    if (!unfinished('privacy-policy.tr.md', `Yürürlük tarihi: 1 Ocak 2027 · Yayımlayan: Ad\n${text}`).length && !unfinished('privacy-policy.tr.md', text).length) { console.log(`✖ the check missed an unfinished text: ${text}`); process.exit(1); }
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
    const gaps = unfinished(file, read('legal', file));
    open += gaps.length;
    if (FINAL) errors.push(...gaps.map((gap) => `legal/${file} ${gap}`));
}

/** The sheet: every text a person pastes from it stands in a block of its own, to the letter. */
const blocks = (sheet) => [...sheet.matchAll(/^```text\n([\s\S]*?)\n```$/gm)].map((m) => m[1]);
const notes = read('review-notes.md').split('\n---\n')[1]?.trim() ?? '';
const pasted = [...Object.keys(LIMITS).map((field) => [`metadata/tr/${field}`, read('metadata', 'tr', field).trim()]), ['review-notes.md', notes]];
const differing = (sheet) => { const there = new Set(blocks(sheet)); return pasted.filter(([, text]) => !there.has(text)).map(([file]) => file); };
const sheet = read('SUBMIT.md');
for (const [file, text] of pasted) if (text && !differing(sheet.replaceAll(text, `${text}.`)).includes(file)) { console.log(`✖ the check missed a changed text in SUBMIT.md: ${file}`); process.exit(1); }
for (const file of differing(sheet)) errors.push(`SUBMIT.md doesn't have the text of ${file}`);
if (!notes || Buffer.byteLength(notes) > 4000) errors.push(`review-notes.md: the notes are ${Buffer.byteLength(notes)} bytes, Apple takes 1 to 4000`);

if (FINAL && open && !errors.length) errors.push(`${open} [placeholders] still to fill in`);

if (errors.length) { console.log(errors.map((e) => `✖ ${e}`).join('\n')); process.exit(1); }
console.log(`✔ store: ${count} Turkish texts fit; ${planted.length} planted mistakes were found; ${open ? `${open} things left to fill in` : 'nothing left to fill in'}`);
