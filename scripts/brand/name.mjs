#!/usr/bin/env node
/**
 * name.mjs: the app is called "Bütçem Evde" wherever a person can see it (ADR-0120).
 *
 *   node scripts/brand/name.mjs           check; exit 1 on a match that ALLOWED doesn't explain
 *   node scripts/brand/name.mjs --list    also print every match that remains, with its reason
 *   node scripts/brand/name.mjs --table   print the matches in what a person can see, as a Markdown table
 *
 * Contract
 *   in : every file git tracks or would track, except demo/, which is the original app.
 *   out: { problems, matches }. Searched for:
 *          everywhere                               the old name, "Şıp" and its spellings (şıp, şip, ŞIP …)
 *          everywhere                               the new name without its own letters ("Butcem Evde", "Bütcem evde" …)
 *          app, widgets, texts, store (SEEN)        "sip" in any word and any case, also in the names of files
 *        A match has to be explained by a line in ALLOWED, and a line there that explains nothing is a
 *        problem too, so the list stays true. Planted mistakes prove that the search can fail.
 *   CI runs this through build.mjs. No dependencies; Node >= 22.
 *   covers: NFR-BRD-001
 */
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
export const NAME = 'Bütçem Evde';

// \b knows only ASCII letters, and case-insensitive search doesn't pair ı with I, so both are written out.
const OLD = /(?<!\p{L})[Şş][ıiIİ][pP](?!\p{L})/gu;
const PLAIN = /(?<!\p{L})b[uüUÜ]t[cçCÇ]em[ \u00a0-]?evde(?!\p{L})/giu;
const RIGHT = [NAME, 'bütçem evde', 'butcemevde', 'butcem-evde'];    // in text, in the wordmark, in identifiers, in file names
const SIP = /sip/gi;
/** What a person can see: the app, its widgets, their texts and settings, and the store pack. */
const SEEN = /^(App|Shared|Widgets|Strings|Config|store)\//;

const PLACES = [
    ['String Catalog', /^Strings\/|\.xcstrings$/], ['Store pack', /^store\//], ['Widgets', /^Widgets\//],
    ['App', /^App\//], ['App and widgets', /^Shared\//], ['Settings of the targets', /^Config\//],
];

/** Where a match may stay, and why. */
const ALLOWED = [
    [/^App\/SipApp\.swift$/, /struct SipApp: App/, 'a type in the code'],
    [/^App\/Intents\/AddRecordIntent\.swift$/, /struct SipShortcuts: AppShortcutsProvider/, 'a type in the code'],
    [/^Widgets\/SipWidgetsBundle\.swift$/, /struct SipWidgetsBundle: WidgetBundle/, 'a type in the code'],
    [/^Shared\/Widgets\/SnapshotEntry\.swift$/, /"sip:|url\.scheme == "sip"/, 'the link from a widget to a tab; iOS opens it, nobody reads it'],
    [SEEN, /^(App\/SipApp\.swift|Widgets\/SipWidgetsBundle\.swift|Config\/Sip(Widgets)?(\.entitlements|-Info\.plist))$/, 'the name of a source file; the built app doesn\'t have it'],
    [/^DESIGN\.md$/, /sound/, 'the name of the drop\'s sound, which the owner allowed'],
    [/^(CLAUDE|PRODUCT)\.md$/, /never "Butcem Evde"/, 'the rule itself, and the name of the drop\'s sound'],
    [/^docs\/architecture\/adr\/0120-/, /./, 'the decision that replaced the name'],
    [/^docs\/implementations\/2026-12-30-butcem-evde\.md$/, /./, 'the record of the change'],
    [/^docs\/(implementations\/2026-12-30-(?!butcem-evde)|status\/NIGHT-LOG)/, /./, 'a finished record from before the change, in the past tense'],
    [/^scripts\/brand\/(name|build)\.mjs$/, /./, 'this search, and the letters of the wordmark before their dots are drawn'],
    [/^scripts\/store\/check\.mjs$/, /./, 'the planted mistakes of the store check'],
];

/** Every wrong or old name in one line of text. `seen`: whether a person can see the file. */
export function wrongNames(text, seen = true) {
    const line = text.normalize('NFC');
    return [
        ...(line.match(OLD) ?? []),
        ...(line.match(PLAIN) ?? []).filter((m) => !RIGHT.includes(m)),
        ...(seen ? line.match(SIP) ?? [] : []),
    ];
}

export function check() {
    const problems = [], matches = [], texts = [], used = new Set();
    const judge = (file, line, text) => {
        for (const match of wrongNames(text, SEEN.test(file))) {
            const entry = ALLOWED.find(([where, what]) => where.test(file) && what.test(text));
            if (!entry) { problems.push(`${file}${line ? `:${line}` : ''} says "${match}": ${text.trim().slice(0, 100)}`); continue; }
            used.add(entry);
            matches.push({ file, line, match, text: text.trim(), why: entry[2] });
        }
    };
    for (const text of ['Şıp', "Şıp'ı aç", 'şıp', 'ŞIP', 'şip', 's\u0327\u0131p', 'Butcem Evde', 'Bütcem Evde', 'BUTCEM EVDE', 'Welcome to sip.']) {
        if (!wrongNames(text).length) problems.push(`the name search missed the planted "${text}"`);
    }
    for (const text of [NAME, 'Bütçem Evde\'yi', 'bütçem evde', 'com.mertefesensoy.butcemevde', 'Şipşak', 'kaşıp']) {
        if (wrongNames(text).length) problems.push(`the name search refuses "${text}"`);
    }
    const files = execFileSync('git', ['-C', ROOT, 'ls-files', '-co', '--exclude-standard', '-z'], { encoding: 'utf8' }).split('\0')
        .filter((f) => f && !f.startsWith('demo/') && !f.startsWith('.claude/') 
            && fs.statSync(path.join(ROOT, f), { throwIfNoEntry: false })?.isFile());   // the demo's sources are a link to a folder
    for (const file of files) {
        if (SEEN.test(file)) judge(file, 0, file);
        const bytes = fs.readFileSync(path.join(ROOT, file));
        if (bytes.includes(0)) continue;    // a picture or a sound: only its name is searched
        texts.push(file);
        bytes.toString('utf8').split('\n').forEach((line, i) => judge(file, i + 1, line));
    }
    for (const entry of ALLOWED) if (!used.has(entry)) problems.push(`scripts/brand/name.mjs allows ${entry[0]} ${entry[1]}, and nothing there needs it`);
    return { problems, matches, texts };
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
    const { problems, matches, texts } = check();
    if (process.argv.includes('--list')) {
        const rows = new Map();
        for (const { file, match, why } of matches) {
            const key = `${file} | ${why}`;
            rows.set(key, [...(rows.get(key) ?? []), match]);
        }
        for (const [key, found] of rows) console.log(`${key} | ${found.length} × ${[...new Set(found)].join(', ')}`);
    }
    if (process.argv.includes('--table')) {
        const place = (file) => PLACES.find(([, where]) => where.test(file))?.[0];
        console.log('| Place | Text files read | Match | Where | Why it stays |\n|---|---|---|---|---|');
        for (const [name] of PLACES) {
            const searched = texts.filter((f) => SEEN.test(f) && place(f) === name).length;
            const found = matches.filter((m) => SEEN.test(m.file) && place(m.file) === name);
            if (!found.length) console.log(`| ${name} | ${searched} | none | | |`);
            for (const { file, line, match, text, why } of found) {
                console.log(`| ${name} | ${searched} | "${match}" | \`${file}\`${line ? `, line ${line}: \`${text.replaceAll('|', '\\|').slice(0, 70)}\`` : ', the file\'s name'} | ${why} |`);
            }
        }
    }
    if (problems.length) { console.log(problems.map((p) => `✖ ${p}`).join('\n')); process.exit(1); }
    console.log(`✔ name: ${NAME} everywhere a person can see it; ${matches.length} matches remain, each with its reason`);
}
