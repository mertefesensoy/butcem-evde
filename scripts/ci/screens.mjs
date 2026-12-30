#!/usr/bin/env node
/**
 * screens.mjs: which screens the app has, for the pictures and the accessibility audits.
 *
 *   node scripts/ci/screens.mjs            what is built and what isn't, for a person
 *   node scripts/ci/screens.mjs --built    one built screen per line: "<name> <-tab or -sheet>"
 *
 * Contract
 *   in : the cases of AppTab and AppSheet in App/Debug/LaunchOptions.swift, and the calls of
 *        `.ready(.<case>)` in the app's Swift files. A screen counts as built when it makes that call,
 *        so nobody keeps a second list. The case has to be written out: `.ready(someVariable)` isn't seen.
 *   out: the list. Exit 1 when the two enums can't be read.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const APP = path.join(path.dirname(fileURLToPath(import.meta.url)), '..', '..', 'App');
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
for (const file of fs.readdirSync(APP, { recursive: true }).map((f) => f.split(path.sep).join('/'))) {
    if (!file.endsWith('.swift') || file.startsWith('Debug/')) continue;
    const code = fs.readFileSync(path.join(APP, file), 'utf8').replace(/^\s*\/\/.*$/gm, '');
    for (const m of code.matchAll(/\.ready\(\s*(?:App(?:Tab|Sheet))?\.(\w+)/g)) calls.add(m[1]);
}
for (const s of screens) s.built = calls.has(s.swift);

if (process.argv.includes('--built')) {
    for (const s of screens.filter((s) => s.built)) console.log(`${s.name} ${s.option}`);
} else {
    for (const s of screens) console.log(`${s.built ? '✔' : '·'} ${s.option} ${s.name}${s.built ? '' : `   not built: no view calls .ready(.${s.swift})`}`);
    console.log(`${screens.filter((s) => s.built).length} of ${screens.length} screens are built`);
}
