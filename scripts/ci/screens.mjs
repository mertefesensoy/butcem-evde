#!/usr/bin/env node
/**
 * screens.mjs: which screens the app has, for the pictures and the accessibility audits.
 *
 *   node scripts/ci/screens.mjs                                    what is built and what isn't, for a person
 *   node scripts/ci/screens.mjs --audits [text]                    one built screen per line: "<name> <-tab or -sheet>";
 *                                                                  with a text, the tabs and the screens it names
 *   node scripts/ci/screens.mjs --pictures <device> <look> <lang>  one picture per line:
 *                                                                  "<picture> <name that gets ready> <launch arguments>"
 *
 * Contract
 *   in : the cases of AppTab and AppSheet in App/Debug/LaunchOptions.swift, and the calls of
 *        `.ready(.<case>)` in the app's Swift files. A screen counts as built when it makes that call,
 *        so nobody keeps a second list. The case has to be written out: `.ready(someVariable)` isn't seen.
 *   out: the list. Exit 1 when the two enums can't be read.
 *   Three things aren't screens: the widget gallery, which exists only for its pictures and isn't audited,
 *   the signature moment, which is a strip of frames of Hedef, and the App Store's pictures.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const APP = path.join(path.dirname(fileURLToPath(import.meta.url)), '..', '..', 'App');
/** Milliseconds after the tap, from docs/design/screens/hedef.md. */
const MOMENT = [0, 190, 380, 560, 730, 900, 980];
const GALLERY = 'araclar';
/** The App Store's 6.9-inch pictures (store/README.md): the picture, the screen that gets ready, how it opens. */
const STORE = [
    ['store-1-hedef', 'hedef', '-tab hedef'], ['store-2-ozet', 'ozet', '-tab ozet'], ['store-3-ay', 'ay', '-sheet ay'],
    ['store-4-borc', 'borc', '-tab borc'], ['store-5-yatirim', 'yatirim', '-tab yatirim'], ['store-6-damla', 'hedef', '-tab hedef -moment 560'],
];
const OPTION = { AppTab: '-tab', AppSheet: '-sheet' };

const screens = [];
let inside = null;
for (const line of fs.readFileSync(path.join(APP, 'Debug', 'LaunchOptions.swift'), 'utf8').split(/\r?\n/)) {
    const start = line.match(/^enum (\w+)/);
    if (start) inside = OPTION[start[1]] ?? null;
    if (line.startsWith('}')) inside = null;
    const found = inside && line.match(/^ {4}case (\w+) = "([a-z-]+)"/);
    if (found) screens.push({ swift: found[1], name: found[2], option: inside });
}
for (const option of Object.values(OPTION)) {
    if (!screens.some((s) => s.option === option)) {
        console.error(`✖ no names for ${option} in App/Debug/LaunchOptions.swift: did its layout change?`);
        process.exit(1);
    }
}

const calls = new Set();
let hasMoment = false;
for (const file of fs.readdirSync(APP, { recursive: true }).map((f) => f.split(path.sep).join('/'))) {
    if (!file.endsWith('.swift')) continue;
    const code = fs.readFileSync(path.join(APP, file), 'utf8').replace(/^\s*\/\/.*$/gm, '');
    for (const m of code.matchAll(/\.ready\(\s*(?:App(?:Tab|Sheet))?\.(\w+)/g)) calls.add(m[1]);
    if (!file.startsWith('Debug/') && /LaunchOptions\.current\.moment\b/.test(code)) hasMoment = true;
}
for (const s of screens) s.built = calls.has(s.swift);

const [mode, device, look, language] = process.argv.slice(2); // with --audits, device is the text
const built = screens.filter((s) => s.built);
if (mode === '--audits') {
    // A commit message names a screen as a whole word: "yeni-kayit" doesn't name "kayit".
    const named = device === undefined ? null : new Set(device.split(/[^\p{L}\d-]+/u));
    for (const s of built.filter((s) => s.name !== GALLERY && (!named || s.option === '-tab' || named.has(s.name)))) console.log(`${s.name} ${s.option}`);
} else if (mode === '--pictures') {
    for (const s of built) {
        if (s.name === GALLERY && (device !== 'small' || look.endsWith('-xxl'))) continue;
        console.log(`${s.name} ${s.name} ${s.option} ${s.name}`);
    }
    if (hasMoment && calls.has('goal') && `${device} ${look} ${language}` === 'small light tr') {
        for (const at of MOMENT) console.log(`moment-${String(at).padStart(3, '0')} hedef -tab hedef -moment ${at}`);
    }
    if (`${device} ${look} ${language}` === 'large light tr') {
        for (const [picture, screen, how] of STORE) if (built.some((s) => s.name === screen)) console.log(`${picture} ${screen} ${how} -plain 1`);
    }
} else {
    for (const s of screens) console.log(`${s.built ? '✔' : '·'} ${s.option} ${s.name}${s.built ? '' : `   not built: no view calls .ready(.${s.swift})`}`);
    console.log(`${built.length} of ${screens.length} screens are built; the moment ${hasMoment ? 'can' : "can't yet"} be frozen`);
}
