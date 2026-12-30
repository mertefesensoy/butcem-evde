#!/usr/bin/env node
/**
 * build.mjs: the one source of the brand's drawings.
 *
 *   node scripts/brand/build.mjs          check only; exit 1 if a drawing is out of date
 *   node scripts/brand/build.mjs --write  write what is out of date
 *   with --measure, also print how far each picture is from the geometry
 *
 * Contract
 *   in : the geometry below, the letters in gabarito.json, and the colours in the front matter of DESIGN.md.
 *   out: brand/source/*.svg            compared byte for byte
 *        Shared/Brand/BrandShapes.swift    compared byte for byte
 *        brand/png/*.png and the app icon's pictures, compared pixel by pixel with a drawing made here.
 *        The pictures of the mark and the bowl came with the kit and pass, so they stay as they came; a
 *        picture that no longer matches the geometry is drawn again by raster.mjs. The app icon's pictures are copies of the kit's.
 *        App/AppIcon.icon, the same icon in layers for iOS 26 and later: frame, lake scene, wallet on top.
 *        Also checks App/Sounds/drip.wav, which scripts/sound/drip.mjs writes, and the app's name (name.mjs).
 *   No dependencies; Node >= 22.
 *   covers: NFR-BRD-001
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { draw, readPNG, stroke, writePNG } from './raster.mjs';
import { check as checkSound } from '../sound/drip.mjs';
import { check as checkName } from './name.mjs';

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
// The app's name in Gabarito SemiBold, 100 steps to the em, y = 0 on the baseline. Three round drops of one
// size stand for the dots of the ü and the cedilla of the ç, which lies deeper where there is water.
const WORDMARK = {
    text: 'butcem evde', em: 100, drop: 6.6,
    dots: [{ x: 74, y: -62.9 }, { x: 95, y: -62.9 }], cedilla: { x: 177.2, y: 15 },
    frame: { x: -2, y: -88, width: 586, height: 114 },
    lake: { frame: { x: -30, y: -125, width: 642, height: 175 }, waterline: -0.8, cedilla: 20 },
};
// The app icon: the lake in an inner frame, and a wallet that breaks out of its lower right corner. The wallet
// has its own grid, placed by `at`, `turn` and `scale`; the banknote behind it is turned once more.
const ICON = {
    scene: { x: 9, y: 9, width: 82, height: 82, r: 15 }, waterline: 65,
    column: { x: 38, top: 38, neck: 5.6, bend: 54.9, spread: 9.5, flare: 31, foot: 65.3 },
    bead: { x: 38, y: 25, r: 7.8 },
    wallet: {
        at: [47, 59.5], turn: -8, scale: 0.98, line: 2.4, body: { width: 48, height: 36, r: 7 },
        note: { x: 9, y: -10, width: 31, height: 24, r: 2.5, turn: [-9, 24, 0] }, noteDot: { x: 22.5, y: -3.2, r: 3.6 },
        clasp: { x: 38, y: 12, r: 7 }, claspDot: { x: 38.6, y: 19, r: 2.3 },
        lira: { x: 14.5, top: 8, stem: 20.5, hook: [7, 0, 11, -4, 11, -10.5], bars: [18.2, 24], bar: { x: 8.5, width: 13, rise: 5.4 }, line: 3.6 },
    },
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
const sig = colour('sig'), derin = colour('derin'), gol = colour('gol'), su = colour('su');
/** A colour of the icon alone, which DESIGN.md names in its table. */
const only = (hex) => { if (!design.includes(hex)) throw new Error(`DESIGN.md no longer names ${hex}, a colour of the icon`); return hex; };
// `line` is every outline and the clasp's dot; the banknote's dot has the wallet's colour.
const ICONS = {
    light: { frame: derin, line: derin, sky: sig, water: gol, wallet: '#FFFFFF', clasp: sig, note: su, lira: derin },
    dark: { frame: only('#041318'), line: '#041318', sky: only('#0C3A43'), water: colour('su', 'colors-dark'), wallet: only('#EAF7F5'), clasp: sig, note: su, lira: derin },
    // iOS lays its own tint over this one, by brightness.
    tinted: { frame: only('#1B1B1D'), line: '#1B1B1D', sky: only('#4A4A4D'), water: only('#9A9A9E'), wallet: '#FFFFFF', clasp: only('#B8B8BC'), note: only('#7C7C80'), lira: '#1B1B1D' },
};

// ── Paths: M, L, C, Q, Z, and A for the half circle over the top of a column ──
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
/** A box with round corners, clockwise. */
function rounded({ x, y, width, height, r }) {
    const [right, bottom, k] = [x + width, y + height, r * (1 - K)];
    return [['M', x + r, y], ['L', right - r, y], ['C', right - k, y, right, y + k, right, y + r], ['L', right, bottom - r],
        ['C', right, bottom - k, right - k, bottom, right - r, bottom], ['L', x + r, bottom], ['C', x + k, bottom, x, bottom - k, x, bottom - r],
        ['L', x, y + r], ['C', x, y + k, x + k, y, x + r, y], ['Z']];
}
const mapped = (commands, point) => commands.map(([c, ...v]) => [c, ...v.flatMap((_, i) => (i % 2 ? [] : point(v[i], v[i + 1])))]);
const turned = (commands, degrees, [cx, cy] = [0, 0]) => {
    const a = (degrees * Math.PI) / 180, cos = Math.cos(a), sin = Math.sin(a);
    return mapped(commands, (x, y) => [cx + (x - cx) * cos - (y - cy) * sin, cy + (x - cx) * sin + (y - cy) * cos]);
};
/** The same path with only M, L, C and Z, for the rasteriser. */
function curves(commands) {
    let from;
    return commands.flatMap((c) => {
        const [command, r, x, y] = c;
        const start = from;
        if (command !== 'Z') from = c.slice(-2);
        // The curve with one control point, written exactly with two.
        if (command === 'Q') return [['C', ...[start, from].flatMap((p) => [p[0] + (2 / 3) * (r - p[0]), p[1] + (2 / 3) * (x - p[1])]), ...from]];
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
const { wallet: W } = ICON;
/** The icon, word for word as the owner wrote it down. */
const sceneSVG = (c) => `<rect width="${G}" height="${G}" fill="${c.sky}"/><path fill="${c.water}" d="${d(box(0, ICON.waterline, G, G - ICON.waterline))}${d(column(ICON.column))}"/>`
    + `<circle cx="${ICON.bead.x}" cy="${ICON.bead.y}" r="${ICON.bead.r}" fill="${c.water}"/>`;
const { note: N, lira: T, clasp: Q } = W;
const walletSVG = (c) => `<g transform="translate(${W.at.join(' ')}) rotate(${W.turn}) scale(${W.scale})" stroke="${c.line}" stroke-width="${W.line}" stroke-linejoin="round">`
    + `<rect x="${N.x}" y="${N.y}" width="${N.width}" height="${N.height}" rx="${N.r}" fill="${c.note}" transform="rotate(${N.turn.join(' ')})"/>`
    + `<circle cx="${W.noteDot.x}" cy="${W.noteDot.y}" r="${W.noteDot.r}" fill="${c.wallet}" stroke="none"/>`
    + `<rect width="${W.body.width}" height="${W.body.height}" rx="${W.body.r}" fill="${c.wallet}"/>`
    + `<path d="M${W.body.width} ${Q.y}H${Q.x}a${Q.r} ${Q.r} 0 0 0 0 ${2 * Q.r}h${W.body.width - Q.x}z" fill="${c.clasp}"/>`
    + `<circle cx="${W.claspDot.x}" cy="${W.claspDot.y}" r="${W.claspDot.r}" fill="${c.line}" stroke="none"/>`
    + `<path d="M${T.x} ${T.top}v${T.stem}c${T.hook.join(' ').replace(/ -/g, '-')}${T.bars.map((y) => `M${T.bar.x} ${y}l${T.bar.width}-${T.bar.rise}`).join('')}"`
    + ` fill="none" stroke="${c.lira}" stroke-width="${T.line}" stroke-linecap="round"/></g>`;
const iconSVG = (c) => svg(1024, 1024, [0, 0, G, G], `<rect width="${G}" height="${G}" fill="${c.frame}"/>`
    + `<clipPath id="scene"><rect x="${ICON.scene.x}" y="${ICON.scene.y}" width="${ICON.scene.width}" height="${ICON.scene.height}" rx="${ICON.scene.r}"/></clipPath>`
    + `<g clip-path="url(#scene)">${sceneSVG(c)}</g>${walletSVG(c)}`);

// The letters, each once, and where they stand.
const font = JSON.parse(read('scripts/brand/gabarito.json').toString('utf8'));
const numbers = (path) => path.match(/[MLQZ][^MLQZ]*/g).map((c) => [c[0], ...(c.slice(1).match(/-?[\d.]+/g) ?? []).map((v) => (v * WORDMARK.em) / 1000)]);
const glyphs = Object.fromEntries(Object.entries(font.letters).map(([letter, { path: outline }]) => [letter, numbers(outline)]));
let pen = 0;
const places = [...WORDMARK.text].flatMap((letter) => {
    const x = pen;
    pen += ((letter === ' ' ? font.space : font.letters[letter].width) * WORDMARK.em) / 1000;
    return letter === ' ' ? [] : [{ letter, x: +x.toFixed(4) }];
});
const word = places.flatMap(({ letter, x: left }) => mapped(glyphs[letter], (x, y) => [x + left, y]));
const { lake: LAKE, dots: DOTS, cedilla: CEDILLA, drop: DROP } = WORDMARK;
const frameOf = ({ x, y, width, height }) => [x, y, width, height];
const dropSVG = ({ x, y }, fill) => `<circle cx="${x}" cy="${y}" r="${DROP}" fill="${fill}"/>`;
const wordSVG = `<path fill="${derin}" d="${d(word)}"/>${DOTS.map((dot) => dropSVG(dot, derin)).join('')}`;
const sunken = { x: CEDILLA.x, y: LAKE.cedilla };
const surface = BOWL.centre + BOWL.inside - 2 * BOWL.inside * BOWL.sample;
const clip = one(BOWL.inside + BOWL.overlap);
const percent = `${BOWL.sample * 100}`;

const texts = {
    ...Object.fromEntries(Object.entries(ICONS).map(([look, c]) => [`brand/source/icon-${look}.svg`, iconSVG(c)])),
    'brand/source/mark.svg': svg(1024, Math.round(10.24 * MARK.height), [0, 0, G, MARK.height],
        `<title>One drop has landed</title><path fill="${derin}" d="${d(barBox)}${markColumn}"/>${beadSVG(derin)}`),
    'brand/source/wordmark-lake.svg': svg(2568, 700, frameOf(LAKE.frame), `<title>bütçem evde, on the lake</title>`
        + `<rect x="${LAKE.frame.x}" y="${LAKE.frame.y}" width="${LAKE.frame.width}" height="${LAKE.frame.height}" fill="${sig}"/>`
        + `<rect x="${LAKE.frame.x}" y="${LAKE.waterline}" width="${LAKE.frame.width}" height="${n(LAKE.frame.y + LAKE.frame.height - LAKE.waterline)}" fill="${derin}"/>`
        + `${wordSVG}${dropSVG(sunken, sig)}`),
    'brand/source/wordmark-single.svg': svg(2344, 456, frameOf(WORDMARK.frame), `<title>bütçem evde, one colour</title>${wordSVG}${dropSVG(CEDILLA, derin)}`),
    'brand/source/bowl-gauge-44.svg': `<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 100 100" role="img" aria-label="Bowl gauge at ${percent} percent">`
        + `<defs><clipPath id="g54461"><circle cx="50" cy="50" r="${clip}"></circle></clipPath></defs><circle cx="50" cy="50" r="${clip}" fill="#FFFFFF"></circle>`
        + `<rect x="0" y="${one(surface)}" width="100" height="100" fill="${sig}" clip-path="url(#g54461)"></rect>`
        + `<circle cx="50" cy="50" r="${one(BOWL.inside + BOWL.ring / 2)}" fill="none" stroke="${derin}" stroke-width="${BOWL.ring}"></circle></svg>`,
};

// ── SwiftUI ──────────────────────────────────────────────────────────────────
const s = (v) => String(+v.toFixed(4));
const point = (x, y) => `CGPoint(x: ${s(x)}, y: ${s(y)})`;
const swiftPath = (commands) => (commands.some(([c]) => c === 'A') ? curves(commands) : commands).map(([c, ...v]) => ({
    M: () => `p.move(to: ${point(v[0], v[1])})`,
    L: () => `p.addLine(to: ${point(v[0], v[1])})`,
    Q: () => `p.addQuadCurve(to: ${point(v[2], v[3])}, control: ${point(v[0], v[1])})`,
    C: () => `p.addCurve(to: ${point(v[4], v[5])}, control1: ${point(v[0], v[1])}, control2: ${point(v[2], v[3])})`,
    Z: () => 'p.closeSubpath()',
})[c]()).map((line) => `        ${line}\n`).join('');
const swiftColour = (hex) => `Color(.sRGB, red: ${[1, 3, 5].map((i) => `0x${hex.slice(i, i + 2)} / 255`).join(', green: ').replace(/, green: (?=[^,]*$)/, ', blue: ')})`;
const swiftBox = (x, y, width, height) => `x: ${s(x)}, y: ${s(y)}, width: ${s(width)}, height: ${s(height)}`;
const swiftDrop = ({ x, y }) => swiftFrame({ x: x - DROP, y: y - DROP, width: 2 * DROP, height: 2 * DROP });
const swiftFrame = (f) => `CGRect(${swiftBox(...frameOf(f))})`;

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

    static let wordmarkFrame = ${swiftFrame(WORDMARK.frame)}
    static let wordmarkInLakeFrame = ${swiftFrame(LAKE.frame)}
    static let wordmarkWaterline: CGFloat = ${s(LAKE.waterline)}

    /// The whole name in one colour, on its own grid.
    static let wordmark: Path = {
        var word = wordmarkAboveWater
        word.addEllipse(in: ${swiftDrop(CEDILLA)})
        return word
    }()

    /// What stands on the lake, and the drop of the ç, which lies in it.
    static let wordmarkAboveWater: Path = {
        var word = Path()
${places.map(({ letter, x }) => `        word.addPath(letter${letter.toUpperCase()}, transform: CGAffineTransform(translationX: ${s(x)}, y: 0))\n`).join('')}${DOTS.map((dot) => `        word.addEllipse(in: ${swiftDrop(dot)})\n`).join('')}        return word
    }()
    static let wordmarkSunkenDrop = Path(ellipseIn: ${swiftDrop(sunken)})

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

    private static func box(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) -> Path {
        Path { p in
            p.move(to: CGPoint(x: x, y: y))
            p.addLine(to: CGPoint(x: x + width, y: y))
            p.addLine(to: CGPoint(x: x + width, y: y + height))
            p.addLine(to: CGPoint(x: x, y: y + height))
            p.closeSubpath()
        }
    }

    // The letters of ${font.font}, ${font.licence.split(',')[0]}. See scripts/brand/gabarito.json.

${Object.entries(glyphs).map(([letter, outline]) => `    private static let letter${letter.toUpperCase()} = Path { p in\n${swiftPath(outline)}    }\n`).join('\n')}}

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
const placed = (commands) => mapped(turned(commands, W.turn), (x, y) => [W.at[0] + x, W.at[1] + y]);
const inWallet = (commands) => placed(mapped(curves(commands), (x, y) => [x * W.scale, y * W.scale]));
/** A part of the wallet: its area, and its outline on top. */
const part = (commands, fill, line) => [{ path: inWallet(commands), fill }, { path: inWallet(stroke(curves(commands), W.line)), fill: line }];
const iconLayers = (c) => ({
    frame: [{ path: box(0, 0, G, G), fill: c.frame }],
    scene: [{ clip: rounded(ICON.scene), shapes: [
        { path: box(0, 0, G, G), fill: c.sky }, { path: [...box(0, ICON.waterline, G, G - ICON.waterline), ...curves(column(ICON.column))], fill: c.water },
        dot(ICON.bead.x, ICON.bead.y, ICON.bead.r, c.water)] }],
    wallet: [
        ...part(turned(rounded(N), N.turn[0], N.turn.slice(1)), c.note, c.line),
        { path: inWallet(circle(W.noteDot.x, W.noteDot.y, W.noteDot.r)), fill: c.wallet },
        ...part(rounded({ x: 0, y: 0, ...W.body }), c.wallet, c.line),
        // The clasp's left end is a half circle, which here is two quarters.
        ...part([['M', W.body.width, Q.y], ['L', Q.x, Q.y], ['C', Q.x - K * Q.r, Q.y, Q.x - Q.r, Q.y + Q.r * (1 - K), Q.x - Q.r, Q.y + Q.r],
            ['C', Q.x - Q.r, Q.y + Q.r * (1 + K), Q.x - K * Q.r, Q.y + 2 * Q.r, Q.x, Q.y + 2 * Q.r], ['L', W.body.width, Q.y + 2 * Q.r], ['Z']], c.clasp, c.line),
        { path: inWallet(circle(W.claspDot.x, W.claspDot.y, W.claspDot.r)), fill: c.line },
        { path: inWallet(stroke(liraPath, T.line)), fill: c.lira },
    ],
});
const [stemFoot, hook] = [T.top + T.stem, T.hook];
const liraPath = [['M', T.x, T.top], ['L', T.x, stemFoot], ['C', ...hook.map((v, i) => v + (i % 2 ? stemFoot : T.x))],
    ...T.bars.flatMap((y) => [['M', T.bar.x, y], ['L', T.bar.x + T.bar.width, y - T.bar.rise]])];
const letters = [{ path: curves(word), fill: derin }, ...DOTS.map(({ x, y }) => dot(x, y, DROP, derin))];
const inside = BOWL.inside + BOWL.overlap;
/** The part of a circle below a level line. */
const segment = (y) => {
    const steps = 256, a = Math.asin((y - BOWL.centre) / inside);
    return Array.from({ length: steps + 1 }, (_, i) => a + (i / steps) * (Math.PI - 2 * a))
        .map((t, i) => [i ? 'L' : 'M', BOWL.centre + inside * Math.cos(t), BOWL.centre + inside * Math.sin(t)]).concat([['Z']]);
};
const square = { x: 0, y: 0, width: G, height: G };
const pictures = {
    ...Object.fromEntries(Object.entries(ICONS).map(([look, c]) => [`icon-${look}`, [1024, 1024, square, Object.values(iconLayers(c)).flat()]])),
    mark: [1024, 922, { ...square, height: MARK.height }, [{ path: [...barBox, ...markBody], fill: derin }, dot(MARK.bead.x, MARK.bead.y, MARK.bead.r, derin)]],
    'wordmark-lake': [2568, 700, LAKE.frame, [
        { path: box(...frameOf(LAKE.frame)), fill: sig }, { path: box(LAKE.frame.x, LAKE.waterline, LAKE.frame.width, LAKE.frame.height), fill: derin }, ...letters,
        dot(sunken.x, sunken.y, DROP, sig)]],
    'wordmark-single': [2344, 456, WORDMARK.frame, [...letters, dot(CEDILLA.x, CEDILLA.y, DROP, derin)]],
    'bowl-gauge-44': [1024, 1024, square, [dot(BOWL.centre, BOWL.centre, inside, '#FFFFFF'), { path: segment(surface), fill: sig },
        { path: [...circle(50, 50, BOWL.inside + BOWL.ring), ...circle(50, 50, BOWL.inside, -1)], fill: derin }]],
};
/**
 * The app icon in layers, for Xcode's actool. Apple publishes no description of icon.json; these keys are the
 * ones that Icon Composer writes in public projects. Groups and layers are listed from front to back. Glass,
 * shadow and highlights are off, so that every look stays the owner's drawing. Each layer is one picture per
 * look, because the wallet and the lake have more than one colour.
 */
const LAYERED = 'App/AppIcon.icon';
const solid = (hex) => ({ solid: `srgb:${[1, 3, 5].map((i) => (parseInt(hex.slice(i, i + 2), 16) / 255).toFixed(5)).join(',')},1.00000` });
const perLook = (value) => Object.keys(ICONS).map((look) => (look === 'light' ? { value: value(look) } : { appearance: look, value: value(look) }));
texts[`${LAYERED}/icon.json`] = `${JSON.stringify({
    'fill-specializations': perLook((look) => solid(ICONS[look].frame)).filter(({ appearance }) => appearance !== 'tinted'),
    groups: [{
        layers: ['wallet', 'scene', 'frame'].map((name) => ({ glass: false, 'image-name-specializations': perLook((look) => `${name}-${look}.png`), name })),
        shadow: { kind: 'none', opacity: 0.5 }, specular: false, translucency: { enabled: false, value: 0.5 },
    }],
    'supported-platforms': { squares: ['iOS'] },
}, null, 2)}\n`;
const layers = Object.fromEntries(Object.entries(ICONS).flatMap(([look, c]) =>
    Object.entries(iconLayers(c)).map(([name, shapes]) => [`${LAYERED}/Assets/${name}-${look}.png`, [1024, 1024, square, shapes]])));

/**
 * Compares a picture with the one drawn here, on white, by two rules.
 *   far     pixels more than 48 of 255 apart: a shape has moved. The kit's pictures were drawn by another
 *           program that softens edges differently: up to 503 pixels in the mark and the bowl. The icon
 *           and the name are drawn here, so nothing is far off until something moves.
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
const files = { ...Object.fromEntries(Object.entries(pictures).map(([name, picture]) => [`brand/png/${name}.png`, picture])), ...layers };
for (const [file, [width, height, view, shapes]] of Object.entries(files)) {
    const drawn = { width, height, pixels: draw(shapes, view, width, height) };
    const { far, colour } = exists(file) ? difference(readPNG(read(file)), drawn) : { far: Infinity, colour: Infinity };
    if (process.argv.includes('--measure')) console.log(`  ${file}: ${far} pixels far off, colours within ${colour.toFixed(1)} of 255`);
    if (far > (/icon/i.test(file) ? LIMIT.icon : LIMIT.other)) stale(file, `differs from the geometry in ${far} pixels`, () => writePNG(drawn));
    else if (colour > LIMIT.colour) stale(file, `has a colour ${colour.toFixed(0)} of 255 off`, () => writePNG(drawn));
}
for (const name of Object.keys(ICONS)) {
    const from = `brand/png/icon-${name}.png`, to = `App/Assets.xcassets/AppIcon.appiconset/${name}.png`;
    if (!exists(to) || !read(to).equals(read(from))) stale(to, `is not ${from}`, () => read(from));
}
// The drop's sound is part of the brand and has its own script, which writes it.
problems.push(...checkSound().problems);
// So is the app's name: name.mjs looks for the old one, and for the new one without its own letters.
problems.push(...checkName().problems);
if (problems.length) {
    console.log(problems.map((p) => `✖ ${p}`).join('\n'));
    process.exit(1);
}
console.log(`✔ brand: ${Object.keys(texts).length} files and ${Object.keys(files).length + 3} pictures match one geometry, the sound is up to date, and the name is right`);
