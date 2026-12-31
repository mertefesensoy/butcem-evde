#!/usr/bin/env node
/**
 * drip.mjs: synthesises the sound of the drop landing.
 *
 *   node scripts/sound/drip.mjs               check App/Sounds/drip.wav; exit 1 if it is out of date or breaks a limit
 *   node scripts/sound/drip.mjs --write       write it
 *   node scripts/sound/drip.mjs --all <dir>   write every variation to <dir>, to listen to, and print its measurements
 *
 * Contract
 *   in : VARIATIONS and CHOSEN below.
 *   out: App/Sounds/drip.wav, 44.1 kHz, mono, 16 bit. Same input, same bytes.
 *   Limits: under 0.2 s, silent from 160 ms on, peak at or below -6 dBFS, and it starts and ends at zero.
 *   scripts/brand/build.mjs runs the same check, so CI does too.
 *   covers: FR-LAK-005
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const FILE = 'App/Sounds/drip.wav';
const RATE = 44100;
const LENGTH = 0.17;    // seconds, the last 10 ms of them silent
const SILENT = 0.16;
const PEAK = 10 ** (-7 / 20);

/**
 * Each voice is a sine whose pitch glides from `from` to `to` hertz in `glide` seconds, evenly to the ear
 * (the same ratio in every millisecond), and then stays there. It starts at `at`, swells in `attack` seconds
 * and fades by a factor e every `fade` seconds. Times are in seconds.
 */
const VARIATIONS = {
    // The owner's first sketch, as written: 420 to 1500 Hz in 70 ms, silent by 160 ms.
    sketch: [{ at: 0, from: 420, to: 1500, glide: 0.07, attack: 0.004, fade: 0.04, gain: 1 }],
    // The same glide with a softer start and a slower fade, so more of it is loud while the pitch is high.
    // It still reaches half its peak 8 ms after the drop lands, within one frame on screen.
    swell: [{ at: 0, from: 420, to: 1500, glide: 0.07, attack: 0.016, fade: 0.055, gain: 1 }],
    // The sketch, and a small second bubble that closes behind it.
    twoBubbles: [
        { at: 0, from: 420, to: 1500, glide: 0.07, attack: 0.004, fade: 0.03, gain: 1 },
        { at: 0.06, from: 1100, to: 2100, glide: 0.04, attack: 0.004, fade: 0.018, gain: 0.45 },
    ],
};
const CHOSEN = 'swell';

// ── Synthesis ────────────────────────────────────────────────────────────────
/** 0 to 1 along half a cosine wave: no corner at either end, so no click. */
const ease = (x) => (x <= 0 ? 0 : x >= 1 ? 1 : (1 - Math.cos(Math.PI * x)) / 2);

function synthesise(voices) {
    const sound = new Float64Array(Math.round(LENGTH * RATE));
    for (const { at, from, to, glide, attack, fade, gain } of voices) {
        const rate = Math.log(to / from) / glide;
        for (let i = 0; i < sound.length; i++) {
            const t = i / RATE - at;
            if (t < 0) continue;
            // The phase is the integral of the pitch. sin(2π·f(t)·t) would overshoot the pitch by far.
            const turns = t < glide ? (from * (Math.exp(rate * t) - 1)) / rate : (to - from) / rate + to * (t - glide);
            const loudness = gain * ease(t / attack) * Math.exp(-Math.max(0, t - attack) / fade) * ease((SILENT - at - t) / 0.03);
            sound[i] += loudness * Math.sin(2 * Math.PI * turns);
        }
    }
    const top = sound.reduce((m, v) => Math.max(m, Math.abs(v)), 0);
    return Int16Array.from(sound, (v) => Math.round((v / top) * PEAK * 32767));
}

function wav(samples) {
    const b = Buffer.alloc(44 + samples.length * 2);
    b.write('RIFF', 0); b.writeUInt32LE(b.length - 8, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16);
    b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22); b.writeUInt32LE(RATE, 24); b.writeUInt32LE(RATE * 2, 28);
    b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(samples.length * 2, 40);
    samples.forEach((v, i) => b.writeInt16LE(v, 44 + i * 2));
    return b;
}

// ── Measurement, from the finished samples ───────────────────────────────────
const dB = (ratio) => (ratio > 0 ? 20 * Math.log10(ratio) : -Infinity);

/** Power in each 2.7 Hz step from 0 to 22050 Hz (a plain radix-2 FFT, padded to 16384). */
function spectrum(samples) {
    const n = 16384, re = new Float64Array(n), im = new Float64Array(n);
    samples.forEach((v, i) => { re[parseInt(i.toString(2).padStart(14, '0').split('').reverse().join(''), 2)] = v / 32768; });
    for (let size = 2; size <= n; size *= 2) {
        for (let start = 0; start < n; start += size) {
            for (let k = 0; k < size / 2; k++) {
                const a = (-2 * Math.PI * k) / size, p = start + k, q = p + size / 2;
                const x = re[q] * Math.cos(a) - im[q] * Math.sin(a), y = re[q] * Math.sin(a) + im[q] * Math.cos(a);
                re[q] = re[p] - x; im[q] = im[p] - y; re[p] += x; im[p] += y;
            }
        }
    }
    return Array.from({ length: n / 2 }, (_, i) => re[i] ** 2 + im[i] ** 2);
}

export function measure(samples) {
    const power = spectrum(samples), total = power.reduce((a, b) => a + b);
    const hertz = (i) => (i * RATE) / 16384;
    const share = (low, high = RATE) => power.reduce((a, v, i) => a + (hertz(i) >= low && hertz(i) < high ? v : 0), 0) / total;
    const peak = samples.reduce((m, v) => Math.max(m, Math.abs(v)), 0);
    const loudestAt = samples.findIndex((v) => Math.abs(v) === peak) / RATE;
    // The pitch, from the time between upward zero crossings.
    const crossings = [];
    for (let i = 1; i < samples.length; i++) {
        if (samples[i - 1] < 0 && samples[i] >= 0) crossings.push((i - 1 + samples[i - 1] / (samples[i - 1] - samples[i])) / RATE);
    }
    const pitches = crossings.slice(1).map((t, i) => 1 / (t - crossings[i]));
    const until = crossings.findIndex((t) => t > 0.12) - 1;    // later ones are too quiet to time
    const lastHeard = samples.findLastIndex((v) => Math.abs(v) > 32768 / 1000) / RATE;
    return {
        seconds: samples.length / RATE,
        peak: dB(peak / 32768),
        first: samples[0],
        last: samples.at(-1),
        loudestAt,
        above60dBUntil: lastHeard,
        afterSilent: samples.slice(Math.round(SILENT * RATE)).reduce((m, v) => Math.max(m, Math.abs(v)), 0),
        // Only means something for a single voice.
        pitchFrom: pitches[0],
        pitchHighest: Math.max(...pitches.slice(0, until)),
        halfPeakAt: samples.findIndex((v) => Math.abs(v) > peak / 2) / RATE,
        strongest: hertz(power.indexOf(Math.max(...power))),
        above800: share(800),
        above6000: share(6000),
    };
}

/** Every limit the finished sound breaks, in words. Empty when it is fine. */
export function problems(m) {
    return [
        [m.seconds < 0.2, `lasts ${m.seconds} s, 0.2 or more`],
        [m.peak <= -6, `peaks at ${m.peak.toFixed(2)} dBFS, above -6`],
        [m.first === 0 && m.last === 0, `starts at ${m.first} and ends at ${m.last}, not at zero`],
        [m.afterSilent === 0, `isn't silent after ${SILENT * 1000} ms`],
        [m.above6000 < 0.001, `has ${(m.above6000 * 100).toFixed(2)}% of its energy above 6 kHz: a click`],
    ].filter(([fine]) => !fine).map(([, text]) => `${FILE} ${text}`);
}

/** The chosen sound's file, and what is wrong with the one in the app. */
export function check() {
    const file = path.join(ROOT, FILE), bytes = wav(synthesise(VARIATIONS[CHOSEN]));
    const now = fs.existsSync(file) ? fs.readFileSync(file) : Buffer.alloc(0);
    const found = now.equals(bytes) ? [] : [`${FILE} is out of date: run node scripts/sound/drip.mjs --write`];
    return { file, bytes, problems: [...found, ...problems(measure(synthesise(VARIATIONS[CHOSEN])))] };
}

// ── Command line ─────────────────────────────────────────────────────────────
if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
    const all = process.argv.indexOf('--all');
    if (all > 0) {
        const dir = process.argv[all + 1];
        if (!dir) throw new Error('--all needs a folder');
        fs.mkdirSync(dir, { recursive: true });
        for (const [name, voices] of Object.entries(VARIATIONS)) {
            const samples = synthesise(voices), m = measure(samples);
            fs.writeFileSync(path.join(dir, `${name}.wav`), wav(samples));
            console.log(`${name}${name === CHOSEN ? ' (chosen)' : ''}`);
            for (const [k, v] of Object.entries(m)) console.log(`  ${k.padEnd(15)} ${Number.isInteger(v) ? v : v.toFixed(4)}`);
        }
    } else {
        const { file, bytes } = check();
        if (process.argv.includes('--write')) {
            fs.mkdirSync(path.dirname(file), { recursive: true });
            fs.writeFileSync(file, bytes);
            console.log(`wrote ${FILE}`);
        }
        const wrong = check().problems;
        if (wrong.length) {
            console.log(wrong.map((p) => `✖ ${p}`).join('\n'));
            process.exit(1);
        }
        console.log(`✔ sound: ${CHOSEN}, ${bytes.length} bytes`);
    }
}
