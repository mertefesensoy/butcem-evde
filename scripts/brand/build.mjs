#!/usr/bin/env node
/**
 * build.mjs: the one source of the brand's drawings.
 *
 *   node scripts/brand/build.mjs          check only; exit 1 if a drawing is out of date
 *   node scripts/brand/build.mjs --write  write what is out of date
 *   with --measure, also print how far each picture is from the geometry
 *
 * Contract
 *   in : the geometry below, and the colours in the front matter of DESIGN.md.
 *   out: brand/source/*.svg            compared byte for byte
 *        Shared/Brand/BrandShapes.swift    compared byte for byte
 *        App/AppIcon.icon                  compared byte for byte
 *        brand/png/*.png and the app icon's pictures, compared pixel by pixel with a drawing made here.
 *        The kit's own pictures pass, so they stay as they came; a picture that no longer matches the
 *        geometry is drawn again by raster.mjs. The app icon's pictures are copies of the kit's.
 *        Also checks App/Sounds/drip.wav, which scripts/sound/drip.mjs writes.
 *   No dependencies; Node >= 22.
 *   covers: NFR-BRD-001
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { draw, outline, readPNG, writePNG } from './raster.mjs';
import { check as checkSound } from '../sound/drip.mjs';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const WRITE = process.argv.includes('--write');
const read = (file) => fs.readFileSync(path.join(ROOT, file));

// ── Geometry ─────────────────────────────────────────────────────────────────
// y points down. A column has a round top of radius `neck`, a first control point at `bend`, a second one
// `spread` from the axis, and meets the water `flare` from the axis at `foot`, just under the waterline.
const MARK = {
    grid: 100, waterline: 69, axis: 50,
    column: { x: 50, top: 38, neck: 6.2, bend: 57.4, spread: 10.5, flare: 40, foot: 69.3 },
    bead: { x: 50, y: 23, r: 8.6 },
    ripples: [{ y: 79.5, half: 19 }, { y: 88.5, half: 10 }], rippleWidth: 3.2,
    // The logo on its own stands on a bar instead of a lake.
    bar: { x: 4, width: 92, bottom: 74 }, height: 90,
};
const WORDMARK = {
    pen: 30,
    s: [['M', 96, 28], ['C', 89, 16, 78, 10, 62, 10], ['C', 42, 10, 28, 21, 28, 38], ['C', 28, 54, 40, 62, 62, 68],
        ['C', 86, 74, 98, 82, 98, 98], ['C', 98, 115, 83, 126, 62, 126], ['C', 44, 126, 32, 120, 24, 107]],
    column: { x: 171, top: -5, neck: 15, bend: 96, spread: 25, flare: 61, foot: 141.5 },
    p: { x: 312, y: 68, r: 58, stem: 254, top: -5, water: 141, bottom: 214 },
    cedilla: { x: 62, r: 17 },
    single: { frame: { x: 0, y: -16, width: 392, height: 240 }, cedilla: 172 },
    // Under water the stem shifts, as it does through a real surface, and the dot lies deeper.
    lake: { frame: { x: -30, y: -50, width: 450, height: 300 }, waterline: 140.5, cedilla: 188, stem: 243 },
};
// Ring and inside, on a grid of 100. The water runs one step under the ring, so no gap shows between them.
const BOWL = { centre: 50, ring: 10, inside: 40, overlap: 1, sample: 0.439 };

// ── Colours ──────────────────────────────────────────────────────────────────
const design = read('DESIGN.md').toString('utf8').replace(/\r\n/g, '\n');
function colour(name, mode = 'colors') {
    const block = design.match(new RegExp(`^${mode}:\\n((?:  .*\\n)+)`, 'm'))?.[1] ?? '';
    const hex = block.match(new RegExp(`^  ${name}: "(#[0-9A-F]{6})"`, 'm'))?.[1];
    if (!hex) throw new Error(`DESIGN.md has no "${name}" under ${mode}`);
    return hex;
}
const sig = colour('sig'), derin = colour('derin'), su = colour('su');
const NIGHT = '#071F26';    // the dark icon's sky, only in DESIGN.md's table
if (!design.includes(NIGHT)) throw new Error(`DESIGN.md no longer names ${NIGHT}, the dark icon's sky`);
const ICONS = {
    light: { sky: sig, water: derin, ripples: true },
    dark: { sky: NIGHT, water: colour('su', 'colors-dark') },
    // iOS lays its own tint over this one, by brightness.
    tinted: { sky: '#1B1B1D', water: '#FFFFFF' },
};

// ── Paths: M, L, C, Z, and A for the half circle over the top of a column ────
const column = ({ x, top, neck, bend, spread, flare, foot }) => [
    ['M', x - neck, top + neck], ['A', neck, x + neck, top + neck],
    ['C', x + neck, bend, x + spread, foot, x + flare, foot], ['L', x - flare, foot],
    ['C', x - spread, foot, x - neck, bend, x - neck, top + neck], ['Z'],
];
const box = (x, y, width, height) => [['M', x, y], ['L', x + width, y], ['L', x + width, y + height], ['L', x, y + height], ['Z']];
/** Four curves, a quarter each. The error is under 0.03% of the radius. `turn` -1 goes round the other way. */
const K = 0.55228475;
function circle(x, y, r, turn = 1) {
    const at = (a, b) => [x + a * r, y + b * r * turn];
    return [['M', ...at(-1, 0)], ['C', ...at(-1, -K), ...at(-K, -1), ...at(0, -1)], ['C', ...at(K, -1), ...at(1, -K), ...at(1, 0)],
        ['C', ...at(1, K), ...at(K, 1), ...at(0, 1)], ['C', ...at(-K, 1), ...at(-1, K), ...at(-1, 0)], ['Z']];
}
/** The same path with its half circles as curves, for SwiftUI and for the rasteriser. */
function curves(commands) {
    let from;
    return commands.flatMap((c) => {
        const [command, r, x, y] = c;
        const start = from;
        if (command !== 'Z') from = c.slice(-2);
        if (command !== 'A') return [c];
        const top = y - r, middle = x - r;
        return [['C', start[0], y - K * r, middle - K * r, top, middle, top], ['C', middle + K * r, top, x, y - K * r, x, y]];
    });
}

// ── SVG, in the kit's own spelling ───────────────────────────────────────────
const n = (v) => String(+v.toFixed(3));
const one = (v) => v.toFixed(1);
/** `tenths` are x values the kit writes with one decimal even when they are whole. */
function d(commands, tenths = []) {
    let at = [0, 0];
    return commands.map(([c, ...v]) => {
        const from = at;
        if (c !== 'Z') at = v.slice(-2);
        const x = (value) => (tenths.includes(value) ? one(value) : n(value));
        if (c === 'Z') return 'Z';
        if (c === 'A') return `A${n(v[0])} ${n(v[0])} 0 0 1 ${n(v[1])} ${n(v[2])}`;
        if (c === 'L' && v[1] === from[1]) return `H${x(v[0])}`;
        if (c === 'L' && v[0] === from[0]) return `V${n(v[1])}`;
        return c + v.map((value, i) => (i % 2 ? n(value) : x(value))).join(' ');
    }).join('');
}
const svg = (width, height, frame, inside, end = '\n') =>
    `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" viewBox="${frame.join(' ')}">${inside}</svg>${end}`;
const markColumn = d(column(MARK.column), [MARK.axis - MARK.column.flare, MARK.axis + MARK.column.flare]);
const beadSVG = (fill) => `<circle cx="${MARK.bead.x}" cy="${MARK.bead.y}" r="${MARK.bead.r}" fill="${fill}"/>`;

const G = MARK.grid, lakeBox = box(0, MARK.waterline, G, G - MARK.waterline);
const barBox = box(MARK.bar.x, MARK.waterline, MARK.bar.width, MARK.bar.bottom - MARK.waterline);
const rippleLine = ({ y, half }) => [['M', MARK.axis - half, y], ['L', MARK.axis + half, y]];
const iconSVG = (name) => {
    const { sky, water, ripples } = ICONS[name];
    return svg(1024, 1024, [0, 0, G, G], `<title>Şıp app icon, ${name}</title><rect width="${G}" height="${G}" rx="0" fill="${sky}"/>`
        + `<path fill="${water}" d="${d(lakeBox)}${markColumn}"/>${beadSVG(water)}`
        + (ripples ? `<g fill="none" stroke="${sky}" stroke-width="${MARK.rippleWidth}" stroke-linecap="round">${MARK.ripples.map((r) => `<path d="${d(rippleLine(r))}"/>`).join('')}</g>` : ''));
};
const { p: P, lake: LAKE, single: SINGLE, cedilla: DOT, pen: PEN } = WORDMARK;
const frameOf = ({ x, y, width, height }) => [x, y, width, height];
const letters = `<g fill="none" stroke="${derin}" stroke-width="${PEN}"><path d="${d(WORDMARK.s)}"></path><circle cx="${P.x}" cy="${P.y}" r="${P.r}"></circle>`
    + `<path d="M${P.stem} ${P.top}V${P.water}"></path></g><path fill="${derin}" d="${d(column(WORDMARK.column))}"></path>`;
const surface = BOWL.centre + BOWL.inside - 2 * BOWL.inside * BOWL.sample;
const clip = one(BOWL.inside + BOWL.overlap);
const percent = `${BOWL.sample * 100}`;

const texts = {
    'brand/source/sip-icon-light.svg': iconSVG('light'),
    'brand/source/sip-icon-dark.svg': iconSVG('dark'),
    'brand/source/sip-icon-tinted.svg': iconSVG('tinted'),
    'brand/source/sip-mark.svg': svg(1024, Math.round(10.24 * MARK.height), [0, 0, G, MARK.height],
        `<title>Şıp mark</title><path fill="${derin}" d="${d(barBox)}${markColumn}"/>${beadSVG(derin)}`),
    'brand/source/sip-wordmark-lake.svg': svg(1500, 1000, frameOf(LAKE.frame),
        `<title>şıp, in the lake</title><rect x="${LAKE.frame.x}" y="${LAKE.frame.y}" width="${LAKE.frame.width}" height="${LAKE.frame.height}" fill="${sig}"/>`
        + `<rect x="${LAKE.frame.x}" y="${LAKE.waterline}" width="${LAKE.frame.width}" height="110" fill="${derin}"/>${letters}`
        + `<path d="M${LAKE.stem} ${P.water}V${P.bottom}" stroke="${su}" stroke-width="${PEN}"></path><circle cx="${DOT.x}" cy="${LAKE.cedilla}" r="${DOT.r}" fill="${sig}"></circle>`),
    'brand/source/sip-wordmark-single.svg': svg(1568, 960, frameOf(SINGLE.frame),
        `<title>şıp, one colour</title>${letters}<path d="M${P.stem} ${P.water - 1}V${P.bottom}" stroke="${derin}" stroke-width="${PEN}"/>`
        + `<circle cx="${DOT.x}" cy="${SINGLE.cedilla}" r="${DOT.r}" fill="${derin}"/>`),
    'brand/source/sip-bowl-gauge-44.svg': `<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 100 100" role="img" aria-label="Bowl gauge at ${percent} percent">`
        + `<defs><clipPath id="g54461"><circle cx="50" cy="50" r="${clip}"></circle></clipPath></defs><circle cx="50" cy="50" r="${clip}" fill="#FFFFFF"></circle>`
        + `<rect x="0" y="${one(surface)}" width="100" height="100" fill="${sig}" clip-path="url(#g54461)"></rect>`
        + `<circle cx="50" cy="50" r="${one(BOWL.inside + BOWL.ring / 2)}" fill="none" stroke="${derin}" stroke-width="${BOWL.ring}"></circle></svg>`,
};

// ── The layered app icon ─────────────────────────────────────────────────────
// Apple describes the format only through Icon Composer. The keys below are ones that icons in public iOS
// projects use, and the build is what proves that they are accepted. Everything is flat, as in the kit: the
// glass, the shadow and the shine that Icon Composer adds by itself are off.
const ICON = 'App/AppIcon.icon';
const CANVAS = 1024;
const rounded = ({ y, half }) => {    // a line with round ends: a box with a circle on each
    const r = MARK.rippleWidth / 2;
    return [...box(MARK.axis - half, y - r, 2 * half, 2 * r), ...circle(MARK.axis - half, y, r), ...circle(MARK.axis + half, y, r)];
};
const onCanvas = (commands) => curves(commands).map(([c, ...v]) => [c, ...v.map((value) => (value * CANVAS) / G)]);
const solid = (hex) => ({ solid: `srgb:${[1, 3, 5].map((i) => (parseInt(hex.slice(i, i + 2), 16) / 255).toFixed(5)).join(',')},1.00000` });
/** One value for each look of the icon; the first is for all looks that aren't named. */
const looks = (light, dark, tinted) => [{ value: light }, { appearance: 'dark', value: dark }, { appearance: 'tinted', value: tinted }];
// From the back to the front.
const iconLayers = [
    { name: '1-lake', path: [...lakeBox, ...column(MARK.column)], colour: 'water' },
    { name: '2-bead', path: circle(MARK.bead.x, MARK.bead.y, MARK.bead.r), colour: 'water' },
    { name: '3-ripples', path: MARK.ripples.flatMap(rounded), colour: 'sky', ripples: true },
];
for (const { name, path: shape, colour: part } of iconLayers) {
    texts[`${ICON}/Assets/${name}.svg`] = svg(CANVAS, CANVAS, [0, 0, CANVAS, CANVAS], `<path fill="${ICONS.light[part]}" d="${d(onCanvas(shape))}"/>`);
}
texts[`${ICON}/icon.json`] = `${JSON.stringify({
    'fill-specializations': [{ value: solid(ICONS.light.sky) }, { appearance: 'dark', value: solid(ICONS.dark.sky) }],
    groups: [{
        layers: iconLayers.map(({ name, colour: part, ripples }) => ({
            'fill-specializations': looks(...['light', 'dark', 'tinted'].map((look) => solid(ICONS[look][part]))),
            glass: false,
            ...(ripples && { 'hidden-specializations': looks(...['light', 'dark', 'tinted'].map((look) => !ICONS[look].ripples)) }),
            'image-name': `${name}.svg`,
            name,
        })).reverse(),    // the file lists the front first
        shadow: { kind: 'none', opacity: 0.5 },
        specular: false,
        translucency: { enabled: false, value: 0.5 },
    }],
    'supported-platforms': { squares: ['iOS'] },
}, null, 2)}\n`;

// ── SwiftUI ──────────────────────────────────────────────────────────────────
const s = (v) => String(+v.toFixed(4));
const point = (x, y) => `CGPoint(x: ${s(x)}, y: ${s(y)})`;
const swiftPath = (commands) => curves(commands).map(([c, ...v]) => ({
    M: () => `p.move(to: ${point(v[0], v[1])})`,
    L: () => `p.addLine(to: ${point(v[0], v[1])})`,
    C: () => `p.addCurve(to: ${point(v[4], v[5])}, control1: ${point(v[0], v[1])}, control2: ${point(v[2], v[3])})`,
    Z: () => 'p.closeSubpath()',
})[c]()).map((line) => `        ${line}\n`).join('');
const swiftColour = (hex) => `Color(.sRGB, red: ${[1, 3, 5].map((i) => `0x${hex.slice(i, i + 2)} / 255`).join(', green: ').replace(/, green: (?=[^,]*$)/, ', blue: ')})`;
const swiftBox = (x, y, width, height) => `x: ${s(x)}, y: ${s(y)}, width: ${s(width)}, height: ${s(height)}`;
const swiftFrame = (f) => `CGRect(${swiftBox(...frameOf(f))})`;
const ring = (stem) => [...box(P.stem - PEN / 2, P.top, PEN, stem - P.top), ...circle(P.x, P.y, P.r + PEN / 2), ...circle(P.x, P.y, P.r - PEN / 2, -1)];

texts['Shared/Brand/BrandShapes.swift'] = `// Generated by scripts/brand/build.mjs. Do not edit: change the geometry there, or the colours in DESIGN.md.

import SwiftUI

/// The brand's drawings, with the same numbers as the files in \`brand/source\`.
///
/// The mark is drawn on a grid ${G} steps wide, y pointing down. The three parts the signature moment moves
/// (\`column\`, \`bead\`, \`ripples\`) are placed by the point where the column's axis meets the waterline, and by
/// \`unit\`, the length of one grid step on screen. At rest they add up to the mark.
enum Brand {
    // MARK: Colours, from DESIGN.md

    static let sig = ${swiftColour(sig)}
    static let derin = ${swiftColour(derin)}
    static let su = ${swiftColour(su)}
    static let suDark = ${swiftColour(colour('su', 'colors-dark'))}
    static let halka = ${swiftColour(colour('halka'))}
    static let halkaDark = ${swiftColour(colour('halka', 'colors-dark'))}

    // MARK: The mark

    /// How far the column's top and the bead's centre stand above the waterline at rest, in grid steps.
    static let columnRise: CGFloat = ${s(MARK.waterline - MARK.column.top)}
    static let beadRise: CGFloat = ${s(MARK.waterline - MARK.bead.y)}
    static let beadRadius: CGFloat = ${s(MARK.bead.r)}

    /// The column of water. \`height\` 1 is the mark's own column, 0 is flat water, and a little over 1 overshoots.
    /// While it is low it is also narrower, by the square root of its height, so that its top stays round.
    /// Its foot stays ${s(MARK.column.foot - MARK.waterline)} steps under the waterline at every height, so no seam shows where it meets the lake.
    static func column(height: CGFloat = 1, at point: CGPoint, unit: CGFloat) -> Path {
        let height = max(height, 0)
        let foot: CGFloat = ${s(MARK.column.foot - MARK.waterline)}
        return columnAtRest.applying(CGAffineTransform(
            a: unit * height.squareRoot(), b: 0, c: 0, d: unit * height,
            tx: point.x, ty: point.y + unit * foot * (1 - height)
        ))
    }

    /// The bead, with its centre \`rise\` steps above the waterline.
    static func bead(rise: CGFloat = beadRise, at point: CGPoint, unit: CGFloat) -> Path {
        let radius = beadRadius * unit
        return Path(ellipseIn: CGRect(x: point.x - radius, y: point.y - rise * unit - radius, width: 2 * radius, height: 2 * radius))
    }

    /// The two short lines under the water. \`spread\` 0 to 1 opens them from the middle; at 0 there is nothing.
    static func ripples(spread: CGFloat = 1, at point: CGPoint, unit: CGFloat) -> Path {
        // A line of no length with round ends would still be a dot.
        guard spread > 0 else { return Path() }
        return ripplesAtRest
            .applying(CGAffineTransform(a: unit * spread, b: 0, c: 0, d: unit, tx: point.x, ty: point.y))
            .strokedPath(StrokeStyle(lineWidth: ${s(MARK.rippleWidth)} * unit, lineCap: .round))
    }

    /// The box the logo is drawn in. Only its width and height matter, for \`aspectRatio\`.
    static let markFrame = ${swiftFrame({ x: 0, y: 0, width: G, height: MARK.height })}

    // MARK: The wordmark

    static let wordmarkFrame = ${swiftFrame(SINGLE.frame)}
    static let wordmarkInLakeFrame = ${swiftFrame(LAKE.frame)}
    static let wordmarkWaterline: CGFloat = ${s(LAKE.waterline)}

    /// The whole word in one colour, on its own grid.
    static let wordmark: Path = {
        var word = letters(stemTo: ${s(P.bottom)})
        word.addEllipse(in: ${swiftFrame({ x: DOT.x - DOT.r, y: SINGLE.cedilla - DOT.r, width: 2 * DOT.r, height: 2 * DOT.r })})
        return word
    }()

    /// The parts of the word that stand on the lake, and the two that lie in it.
    static let wordmarkAboveWater = letters(stemTo: ${s(P.water)})
    static let wordmarkCedilla = Path(ellipseIn: ${swiftFrame({ x: DOT.x - DOT.r, y: LAKE.cedilla - DOT.r, width: 2 * DOT.r, height: 2 * DOT.r })})
    static let wordmarkSunkenStem = box(${swiftBox(LAKE.stem - PEN / 2, P.water, PEN, P.bottom - P.water)})

    // MARK: The bowl

    /// The ring's thickness, as a share of the bowl's width. What is left is the inside, and the level is a share of that.
    static let bowlRing: CGFloat = ${s(BOWL.ring / 100)}
    /// How far the water runs under the ring, so that no gap shows between them.
    static let bowlOverlap: CGFloat = ${s(BOWL.overlap / 100)}

    /// Fits a drawing's box into \`rect\`, centred, in proportion.
    static func fit(_ frame: CGRect, in rect: CGRect) -> CGAffineTransform {
        let unit = min(rect.width / frame.width, rect.height / frame.height)
        return CGAffineTransform(a: unit, b: 0, c: 0, d: unit, tx: rect.midX - unit * frame.midX, ty: rect.midY - unit * frame.midY)
    }

    // MARK: Paths

    /// The bar the logo stands on when there is no lake, from the waterline's middle.
    fileprivate static let bar = box(${swiftBox(MARK.bar.x - MARK.axis, 0, MARK.bar.width, MARK.bar.bottom - MARK.waterline)})
    fileprivate static let waterlineMiddle = CGPoint(x: ${s(MARK.axis)}, y: ${s(MARK.waterline)})

    private static let columnAtRest = Path { p in
${swiftPath(column({ ...MARK.column, x: 0, top: MARK.column.top - MARK.waterline, bend: MARK.column.bend - MARK.waterline, foot: MARK.column.foot - MARK.waterline }))}    }

    private static let ripplesAtRest = Path { p in
${swiftPath(MARK.ripples.flatMap(({ y, half }) => [['M', -half, y - MARK.waterline], ['L', half, y - MARK.waterline]]))}    }

    private static func letters(stemTo bottom: CGFloat) -> Path {
        var word = letterS.strokedPath(StrokeStyle(lineWidth: ${PEN}))
        word.addPath(letterI)
        word.addPath(bowlOfP)
        word.addPath(box(x: ${s(P.stem - PEN / 2)}, y: ${s(P.top)}, width: ${PEN}, height: bottom + ${s(-P.top)}))
        return word
    }

    /// Every part runs clockwise and only holes run the other way, so parts that overlap fill as one.
    private static func box(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) -> Path {
        Path { p in
            p.move(to: CGPoint(x: x, y: y))
            p.addLine(to: CGPoint(x: x + width, y: y))
            p.addLine(to: CGPoint(x: x + width, y: y + height))
            p.addLine(to: CGPoint(x: x, y: y + height))
            p.closeSubpath()
        }
    }

    private static let letterS = Path { p in
${swiftPath(WORDMARK.s)}    }

    private static let letterI = Path { p in
${swiftPath(column(WORDMARK.column))}    }

    /// Two circles in opposite directions, so the inner one is a hole.
    private static let bowlOfP = Path { p in
${swiftPath([...circle(P.x, P.y, P.r + PEN / 2), ...circle(P.x, P.y, P.r - PEN / 2, -1)])}    }
}

/// The logo in one colour. Give it the proportions of \`Brand.markFrame\`.
struct BrandMark: Shape {
    func path(in rect: CGRect) -> Path {
        let fit = Brand.fit(Brand.markFrame, in: rect)
        let point = Brand.waterlineMiddle.applying(fit)
        var mark = Brand.column(at: point, unit: fit.a)
        mark.addPath(Brand.bead(at: point, unit: fit.a))
        mark.addPath(Brand.bar.applying(CGAffineTransform(a: fit.a, b: 0, c: 0, d: fit.a, tx: point.x, ty: point.y)))
        return mark
    }
}

/// The wordmark in one colour. Give it the proportions of \`Brand.wordmarkFrame\`.
struct BrandWordmark: Shape {
    func path(in rect: CGRect) -> Path {
        Brand.wordmark.applying(Brand.fit(Brand.wordmarkFrame, in: rect))
    }
}
`;

// ── Pictures ─────────────────────────────────────────────────────────────────
const dot = (x, y, r, fill) => ({ path: circle(x, y, r), fill });
const markBody = curves(column(MARK.column));
const iconShapes = ({ sky, water, ripples }) => [
    { path: box(0, 0, G, G), fill: sky }, { path: [...lakeBox, ...markBody], fill: water },
    dot(MARK.bead.x, MARK.bead.y, MARK.bead.r, water), ...(ripples ? MARK.ripples.map((r) => ({ path: rounded(r), fill: sky })) : []),
];
const word = (stem) => [outline(WORDMARK.s, PEN), curves(column(WORDMARK.column)), ring(stem)].map((path) => ({ path, fill: derin }));
const inside = BOWL.inside + BOWL.overlap;
/** The part of a circle below a level line. */
const segment = (y) => {
    const steps = 256, a = Math.asin((y - BOWL.centre) / inside);
    return Array.from({ length: steps + 1 }, (_, i) => a + (i / steps) * (Math.PI - 2 * a))
        .map((t, i) => [i ? 'L' : 'M', BOWL.centre + inside * Math.cos(t), BOWL.centre + inside * Math.sin(t)]).concat([['Z']]);
};
const square = { x: 0, y: 0, width: G, height: G };
const pictures = {
    'sip-icon-light': [1024, 1024, square, iconShapes(ICONS.light)],
    'sip-icon-dark': [1024, 1024, square, iconShapes(ICONS.dark)],
    'sip-icon-tinted': [1024, 1024, square, iconShapes(ICONS.tinted)],
    'sip-mark': [1024, 922, { ...square, height: MARK.height }, [{ path: [...barBox, ...markBody], fill: derin }, dot(MARK.bead.x, MARK.bead.y, MARK.bead.r, derin)]],
    'sip-wordmark-lake': [1500, 1000, LAKE.frame, [
        { path: box(...frameOf(LAKE.frame)), fill: sig }, { path: box(LAKE.frame.x, LAKE.waterline, LAKE.frame.width, 110), fill: derin }, ...word(P.water),
        { path: box(LAKE.stem - PEN / 2, P.water, PEN, P.bottom - P.water), fill: su }, dot(DOT.x, LAKE.cedilla, DOT.r, sig)]],
    'sip-wordmark-single': [1568, 960, SINGLE.frame, [...word(P.bottom), dot(DOT.x, SINGLE.cedilla, DOT.r, derin)]],
    'sip-bowl-gauge-44': [1024, 1024, square, [dot(BOWL.centre, BOWL.centre, inside, '#FFFFFF'), { path: segment(surface), fill: sig },
        { path: [...circle(50, 50, BOWL.inside + BOWL.ring), ...circle(50, 50, BOWL.inside, -1)], fill: derin }]],
};
/**
 * Compares a picture with the one drawn here, on white, by two rules.
 *   far     pixels more than 48 of 255 apart: a shape has moved. The kit's pictures were drawn by another
 *           program that softens edges differently: 0, 0 and 32 pixels in the icons, up to 503 in the
 *           others. Moving a part of the icon by half a pixel (0.05 steps) already gives 38 to 241.
 *   colour  the largest difference where the drawing is one flat colour, away from every edge. A brand
 *           colour that changes by a few levels moves no edge, so only this rule sees it.
 */
const LIMIT = { icon: 36, other: 600, colour: 2 };
function difference(a, b) {
    if (a.width !== b.width || a.height !== b.height) return { far: Infinity, colour: Infinity };
    let far = 0, colour = 0;
    const row = b.width * 4;
    const flat = (i) => {
        const x = (i / 4) % b.width, y = Math.floor(i / row);
        if (!x || !y || x === b.width - 1 || y === b.height - 1) return false;
        for (const step of [-row - 4, -row, -row + 4, -4, 4, row - 4, row, row + 4]) {
            for (let c = 0; c < 4; c++) if (b.pixels[i + step + c] !== b.pixels[i + c]) return false;
        }
        return true;
    };
    for (let i = 0; i < a.pixels.length; i += 4) {
        let worst = Math.abs(a.pixels[i + 3] - b.pixels[i + 3]);
        for (let c = 0; c < 3; c++) {
            const on = (p) => 255 + ((p[i + c] - 255) * p[i + 3]) / 255;
            worst = Math.max(worst, Math.abs(on(a.pixels) - on(b.pixels)));
        }
        if (worst > 48) far++;
        if (worst > colour && flat(i)) colour = worst;
    }
    return { far, colour };
}

// ── Write or check ───────────────────────────────────────────────────────────
const problems = [];
const stale = (file, why, fix) => {
    if (!WRITE) return problems.push(`${file} ${why}: run node scripts/brand/build.mjs --write`);
    fs.mkdirSync(path.dirname(path.join(ROOT, file)), { recursive: true });
    fs.writeFileSync(path.join(ROOT, file), fix());
    console.log(`wrote ${file}`);
};
const exists = (file) => fs.existsSync(path.join(ROOT, file));
for (const [file, text] of Object.entries(texts)) {
    if (!exists(file) || read(file).toString('utf8').replace(/\r\n/g, '\n') !== text) stale(file, 'is out of date', () => text);
}
for (const [name, [width, height, view, shapes]] of Object.entries(pictures)) {
    const file = `brand/png/${name}.png`;
    const drawn = { width, height, pixels: draw(shapes, view, width, height) };
    const { far, colour } = exists(file) ? difference(readPNG(read(file)), drawn) : { far: Infinity, colour: Infinity };
    if (process.argv.includes('--measure')) console.log(`  ${file}: ${far} pixels far off, colours within ${colour.toFixed(1)} of 255`);
    if (far > (name.includes('icon') ? LIMIT.icon : LIMIT.other)) stale(file, `differs from the geometry in ${far} pixels`, () => writePNG(drawn));
    else if (colour > LIMIT.colour) stale(file, `has a colour ${colour.toFixed(0)} of 255 off`, () => writePNG(drawn));
}
for (const name of Object.keys(ICONS)) {
    const from = `brand/png/sip-icon-${name}.png`, to = `App/Assets.xcassets/AppIcon.appiconset/${name}.png`;
    if (!exists(to) || !read(to).equals(read(from))) stale(to, `is not ${from}`, () => read(from));
}
// The drop's sound is part of the brand and has its own script, which writes it.
problems.push(...checkSound().problems);
if (problems.length) {
    console.log(problems.map((p) => `✖ ${p}`).join('\n'));
    process.exit(1);
}
console.log(`✔ brand: ${Object.keys(texts).length} files and ${Object.keys(pictures).length + 3} pictures match one geometry, and the sound is up to date`);
