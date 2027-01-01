/**
 * rooms.mjs: the App Store pictures, "Evin içi". The owner chose this composition out of three on 1 January 2027.
 *
 * The house is cut open. Every panel is a room, the gap between two panels is the wall, and every screen is a thing in
 * its room: the front door, the window over the lake, a page on the fridge, the pantry's cupboard, a picture on the
 * wall, and a calendar on the locked door at night. One water pipe runs under all rooms and crosses every seam.
 *
 * True numbers: the jars are 4/9, 2/6 and 11/24 full and the bowl in the kitchen 36.6%, as in the captures beside them.
 * The lake outside the window stands where it stands in the app: the sill is the lake's zero, but for 4% behind it.
 */
import { SYMBOLS } from '../../art/symbols.mjs';
import { W, H, PITCH, GAP, n, color, fill, line, drawn, dot, rect, box, group, caption, label, keep, screen, wallet, inPanel, strip, reset } from './kit.mjs';

export const PANELS = 6;
/** Top of the floor, its thickness, and the middle of the pipe under it. */
const FLOOR = 2600, BOARD = 60, PIPE = 2772;
const END = (PANELS - 1) * PITCH + W;
/** Figures of the sample that are drawn outside a capture. check.mjs compares them with MoneyCore's. */
export const FIGURES = { paid: [[4, 9], [2, 6], [11, 24]], savings: 36.6 };

const ring = (x, y, r, c = 'kum', w = 15, inside = 'none') => `<circle cx="${n(x)}" cy="${n(y)}" r="${n(r)}" fill="${color(inside)}" stroke="${color(c)}" stroke-width="${n(w)}"/>`;
const clip = (id, shape, art) => `<clipPath id="${id}">${shape}</clipPath><g clip-path="url(#${id})">${art}</g>`;

const plant = (x, y, k = 1, pot = 'su', leaf = 'uzak') => group(
    line('M0 -150V-330') + drawn('M0 -230C0 -300 -60 -340 -140 -336C-140 -262 -84 -224 0 -230Z', leaf) + drawn('M0 -280C0 -356 62 -404 152 -396C150 -318 88 -272 0 -280Z', leaf) + drawn('M0 -330C-10 -400 20 -452 70 -478C96 -420 66 -350 0 -330Z', leaf)
    + drawn('M-66 -122H66L50 0H-50Z', pot) + drawn('M-82 -156H82V-116H-82Z', pot), { x, y, size: k });
/** A glass of tea on its saucer, with a spoon: wide rim, slim waist, round belly. */
const GLASS = 'M-50 -176C-50 -142 -31 -132 -31 -108C-31 -88 -47 -80 -47 -54C-47 -30 -36 -18 -22 -18H22C36 -18 47 -30 47 -54C47 -80 31 -88 31 -108C31 -132 50 -142 50 -176Z';
const tea = (id, x, y, k = 1) => group(line('M8 -70L70 -236', 'derin', 11) + fill(GLASS, 'white') + clip(id, `<path d="${GLASS}"/>`, rect(-60, -146, 120, 140, 'su')) + line(GLASS, 'derin', 11)
    + drawn('M-88 -18H88L66 6H-66Z', 'white', 11), { x, y: y - 6, size: k });
/** The cat, from behind. Its seat is at y = 0; its tail hangs over an edge or lies on the floor. */
const HANGS = 'M70 -30C132 -36 158 14 140 66C130 98 138 124 160 130', LIES = 'M70 -32H168C226 -32 236 -84 204 -112';
const cat = (x, y, k = 1, { sx = 1, tail = HANGS } = {}) => group(
    line(tail, 'derin', 60) + line(tail, 'white', 33)
    + drawn('M-100 0C-124 -92 -84 -176 -52 -206H52C84 -176 124 -92 100 0Z')
    + line('M-52 -6C-34 -40 -44 -84 -84 -92M52 -6C34 -40 44 -84 84 -92', 'derin', 11)
    + drawn('M-82 -232C-96 -288 -92 -326 -82 -346C-62 -340 -42 -322 -30 -304H30C42 -322 62 -340 82 -346C92 -326 96 -288 82 -232C66 -186 -66 -186 -82 -232Z')
    + line('M-21 -292v22M0 -292v32M21 -292v22', 'derin', 11), { x, y, size: k, sx });
/** Books that lie on each other, their backs to the left. */
const books = (x, y) => [[0, 300, 'su'], [26, 250, 'uzak'], [10, 220, 'su']].map(([dx, w, c], i) => group(
    drawn(`M${w} -58H26Q0 -58 0 -31T26 -4H${w}`, c, 12) + `<path d="M${w - 8} -47H40V-15H${w - 8}Z" fill="${color('white')}"/>` + line(`M${w} -58H26Q0 -58 0 -31T26 -4H${w}M40 -47V-15M62 -31H${w - 20}`, 'derin', 9), { x: x + dx, y: y - 4 - i * 58 })).join('');
/** One of the app's symbols, as it is drawn in the app: one line and one bead. */
const symbol = (name, x, y, size, tint = 'yatirim') => group(line(SYMBOLS[name].lines.join(''), 'derin', 1.8) + dot(SYMBOLS[name].bead[0], SYMBOLS[name].bead[1], SYMBOLS[name].bead[2] ?? 2.1, tint), { x: x - size / 2, y: y - size / 2, size: size / 24 });
/** A jar with water up to `part` of its inside. Its foot is at y. */
function jar(id, x, y, part) {
    const inside = 262, level = -12 - inside * part;
    return group(box(-112, -300, 224, 300, 'dip', 44, 14, 'kum')
        + clip(id, `<rect x="-99" y="${-12 - inside}" width="198" height="${inside}" rx="32"/>`, rect(-110, level, 220, 400, 'sig')) + line(`M-60 ${-236}v84`, 'kum', 12)
        + box(-92, -348, 184, 50, 'su', 12, 14, 'kum'), { x, y });
}

/* ------------------------------------------------------------------ rooms */

/** 1. In front of the house: the phone is its door. Everything stands on one axis, x = 660. */
function front() {
    const mid = W / 2;
    let a = box(950, 640, 116, 270, 'white', 6) + box(932, 616, 152, 50, 'su', 8);
    a += fill(`M${mid} 690L1420 1117V${FLOOR}H-100V1117Z`, 'white');
    for (let y = 1010; y < FLOOR - 40; y += 118) { const half = (y - 690) * 1.72 - 60; a += line(`M${n(Math.max(-60, mid - half))} ${y}H${n(Math.min(W + 30, mid + half))}`, 'kum', 10); }
    // the outer wall, cut through, ends under the roof
    a += rect(W - 24, 1040, 90, FLOOR - 1040, 'derin');
    const roof = `M-80 1120L${mid - 22} 704Q${mid} 691 ${mid + 22} 704L1400 1120`;
    a += line(roof, 'derin', 112) + line(roof, 'su', 80) + [70, 216, 362, 508].map((x) => { const y = 1120 - (x + 80) * 0.5794; return line(`M${x} ${n(y)}l46 -26.6M${W - x} ${n(y)}l-46 -26.6`, 'derin', 10); }).join('');
    // the mark in the round window: the drop has just landed
    a += clip('attic', `<circle cx="${mid}" cy="936" r="92"/>`, rect(mid - 100, 836, 200, 200, 'sig') + group(`<path fill="${color('gol')}" d="M0 69H100V110H0ZM43.8 44.2A6.2 6.2 0 0 1 56.2 44.2C56.2 56 62 69.3 90 69.3H10C38 69.3 43.8 56 43.8 44.2Z"/>` + dot(50, 23, 8.6, 'gol'), { x: mid - 100, y: 832, size: 2 })) + ring(mid, 936, 92, 'derin', 18);
    // the door
    a += box(274, 1092, 772, FLOOR - 1092 + 10, 'su', 54, 18) + screen('ozet', 334, 1140, 652, { frame: 14 });
    a += box(260, 1390, 30, 96, 'kum', 8, 11) + box(260, 1960, 30, 96, 'kum', 8, 11) + ring(1017, 1850, 20, 'derin', 11, 'kum');
    // the lantern on its bracket
    a += group(box(56, 1236, 34, 110, 'su', 8, 12) + line('M90 1290H166V1330M90 1326L126 1290', 'derin', 14) + drawn('M110 1398H222L200 1534H132Z', 'sig') + drawn('M94 1398L166 1340L238 1398Z', 'su') + box(136, 1534, 60, 22, 'su', 8, 12), { x: -18 });
    // the letter box, with a letter
    a += group(box(-62, -108, 124, 112, 'white', 4, 11) + line('M-58 -102L0 -50L58 -102', 'derin', 9), { x: 1172, y: 1470, turn: -5 }) + box(1090, 1440, 164, 150, 'su', 18, 14) + box(1078, 1424, 188, 46, 'su', 14, 14) + line('M1130 1524h84', 'derin', 12);
    // two steps; the pot and the wallet stand on the lower one
    a += box(206, FLOOR - 28, 908, 58, 'white', 12) + box(56, FLOOR + 26, 1208, 72, 'white', 12);
    a += plant(168, FLOOR + 22, 0.92) + keep('wallet', 950, FLOOR - 250, 284, 276, wallet(1092, FLOOR - 82, 5.6, 6));
    a = clip('outside', `<rect x="-60" y="-60" width="${W + 60 + GAP / 2}" height="${H + 120}"/>`, a);
    return a + caption('Ev bütçen|tek yerde', 'Gelir, gider, borç ve yatırım');
}

/** 2. The window over the lake: the phone is its middle part, and the lake goes on beside it. Rows of the capture. */
const LAKE = { x: 246, y: 800, w: 828, from: 156, goal: 453, water: 1597, to: 2600 };
function livingRoom() {
    const k = LAKE.w / W, at = (row) => LAKE.y + (row - LAKE.from) * k, water = at(LAKE.water), sill = at(LAKE.to);
    const far = (x, s) => group(fill('M-20 20V-60C30 -110 90 -104 150 -44V20Z', 'uzak'), { x, y: water, sx: s });
    let a = box(112, LAKE.y - 24, 1096, sill - LAKE.y + 40, 'su', 12, 18);
    a += clip('lake', `<rect x="138" y="${LAKE.y}" width="1044" height="${n(sill - LAKE.y)}"/>`, rect(100, LAKE.y, 1120, 1700, 'sig') + far(112, 1) + far(1208, -1) + rect(100, water, 1120, 1000, 'derin')
        + line(`M112 ${n(at(LAKE.goal + 1))}H1208`, 'derin', 6, ' stroke-dasharray="0.1 15"'));
    a += screen('damla', LAKE.x, LAKE.y, LAKE.w, { window: [0, LAKE.from, W, LAKE.to - LAKE.from], r: 4, frame: 16, edge: 'su' }) + line(`M${LAKE.x - 20} ${LAKE.y}V${n(sill)}M${LAKE.x + LAKE.w + 20} ${LAKE.y}V${n(sill)}`, 'derin', 9);
    const curtain = (x, s) => group(drawn('M0 0H170C166 330 150 640 74 900H-16Z', 'uzak') + line('M56 22C54 340 40 644 16 880M114 22C110 340 90 620 46 880', 'derin', 9)
        + drawn('M-16 930H74C100 1140 112 1370 116 1580H-26Z', 'uzak') + line('M18 960C24 1160 30 1380 32 1564M48 960C62 1160 72 1380 76 1564', 'derin', 9) + box(-32, 888, 122, 54, 'white', 24), { x, y: 748, sx: s });
    a += curtain(90, 1) + curtain(1230, -1) + line('M90 738H1230', 'derin', 30) + line('M90 738H1230', 'su', 8) + dot(90, 738, 27) + dot(1230, 738, 27);
    // the radiator under the sill, fed by the pipe
    const warm = sill + 92;
    a += line(`M1060 ${n(warm + 74)}H1146V${PIPE - 70}`, 'derin', 46) + line(`M1060 ${n(warm + 74)}H1146V${PIPE - 70}`, 'kum', 19) + box(1114, PIPE - 78, 64, 40, 'su', 10, 14);
    a += Array.from({ length: 11 }, (_, i) => box(224 + i * 76, warm, 76, 142, 'uzak', 28)).join('');
    a += box(60, sill, 1200, 58, 'white', 12) + keep('wallet', 88, sill - 166, 176, 168, wallet(174, sill - 63, 3.3, -6)) + keep('cat', 984, sill - 290, 246, 400, cat(1144, sill + 4, 0.82, { sx: -1 }));
    return a + caption('Damlaya damlaya|göl olur', 'Hedefine para ekledikçe su yükselir');
}

/** 3. The kitchen: the month hangs on the fridge, and the tap drips into the bowl of the savings rate. */
const SINK = 1128, PAPER = '#F2F2F7'; // the page of iOS lists, so that the sheet is the screen's own ground
function kitchen() {
    let a = '';
    for (let y = 690; y < FLOOR - 20; y += 150) a += line(`M-30 ${y}H${W + 30}`, 'uzak', 8);
    for (let x = 60; x < W; x += 150) a += line(`M${x} 690V${FLOOR - 20}`, 'uzak', 8);
    a += box(140, FLOOR - 40, 120, 40, 'derin', 8) + box(712, FLOOR - 40, 120, 40, 'derin', 8);
    a += box(56, 744, 860, FLOOR - 744 - 28, 'white', 72, 20) + line('M56 956H916', 'derin', 18) + line('M862 824v72M862 1016v240', 'derin', 22);
    // the page under two magnets
    const page = { x: 124, y: 1104, w: 676, turn: -1.4 }, high = page.w * 1962 / 1248, sheet = `x="-26" y="-88" width="${page.w + 52}" height="${n(high + 88)}" rx="10"`;
    a += group(`<rect ${sheet} fill="${PAPER}"/>`, page) + screen('ay', page.x, page.y, page.w, { window: [36, 424, 1248, 1962], r: 1, frame: 0, turn: page.turn }) + group(`<rect ${sheet} fill="none" stroke="${color('derin')}" stroke-width="13"/>`, page);
    a += ring(290, 1048, 32, 'derin', 11, 'su') + ring(634, 1040, 32, 'derin', 11, 'su');
    // a child's picture of the house
    a += group(box(0, 0, 206, 176, 'kum', 6, 10) + line('M44 92L102 42L160 92M62 86V144H142V86M92 144V112h22v32', 'su', 9) + line('M20 150h166', 'su', 7) + dot(168, 38, 11, 'su'), { x: 600, y: 2342, turn: 5 }) + ring(716, 2350, 24, 'derin', 10, 'gol');
    // the tap comes out of the wall
    const spout = `M${W - 20} 1540H${SINK + 58}Q${SINK} 1540 ${SINK} 1598V1600`;
    a += line(spout, 'derin', 82) + line(spout, 'kum', 52) + box(1262, 1478, 40, 124, 'su', 8, 13) + box(1186, 1448, 48, 58, 'su', 6, 13) + box(1140, 1412, 140, 42, 'su', 18, 13) + box(SINK - 50, 1630, 100, 32, 'su', 8, 13);
    a += dot(SINK, 1738, 34);
    // the bowl: open at the top, its water at the savings rate of its inside
    const r = 136, inner = r - 20, lip = -84, level = inner - (inner - lip) * FIGURES.savings / 100, half = Math.sqrt(inner * inner - level * level), side = Math.sqrt(r * r - lip * lip), y = 1986;
    const glass = `M${n(-side)} ${lip}A${r} ${r} 0 1 0 ${n(side)} ${lip}Z`;
    a += group(fill(glass, 'derin') + clip('bowl', `<circle r="${inner}"/>`, rect(-r, lip, 2 * r, 2 * r, 'white') + rect(-r, level, 2 * r, 2 * r, 'su')) + line(`M${n(-side - 16)} ${lip}H${n(-side + 6)}M${n(side - 6)} ${lip}H${n(side + 16)}`, 'derin', 24), { x: SINK, y });
    a += box(964, 2158, 360, FLOOR - 2158, 'su', 8, 18) + box(944, 2122, 400, 56, 'white', 12, 18);
    a += box(SINK - 128, 2222, 256, 156, 'kum', 14, 13) + label('Tasarruf', SINK, 2284, 48, 256) + label(`%${String(FIGURES.savings).replace('.', ',')}`, SINK, 2356, 72, 256) + line(`M${SINK - 62} 2452h124`, 'derin', 18);
    return a + caption('Bu ay elinde|ne kaldı?', 'Gelirden gider çıkınca kalan');
}

/** 4. The pantry: the phone is the cupboard's door, every debt is a jar with its name on the shelf. */
function pantry() {
    let a = line('M1092 -80V700', 'kum', 12) + drawn('M984 788C984 720 1030 690 1092 690S1200 720 1200 788Z', 'su', 14, 'kum') + dot(1092, 820, 26, 'kum');
    a += box(124, FLOOR - 46, 72, 44, 'dip', 8, 13, 'kum') + box(734, FLOOR - 46, 72, 44, 'dip', 8, 13, 'kum') + box(72, 812, 786, FLOOR - 812 - 46, 'su', 16, 14, 'kum') + box(44, 770, 842, 60, 'su', 12, 14, 'kum');
    // the phone stands in the open drawer
    a += screen('borc', 115, 876, 700, { frame: 14, window: [0, 0, W, 2640] }) + box(84, 2212, 762, 156, 'su', 12, 13, 'derin') + box(115, 2388, 700, 134, 'su', 10, 12, 'derin') + line('M395 2290h140M395 2455h140', 'derin', 24);
    FIGURES.paid.forEach(([paid, all], i) => {
        const y = 1420 + i * 500;
        a += jar(`jar${i}`, 1092, y - 14, paid / all) + box(916, y, 352, 88, 'sig', 10, 14, 'derin') + label(`${all - paid} taksit kaldı`, 1092, y + 60, 46, 352);
    });
    return a + caption('Kaç taksit|kaldı?', 'Her borçta ödenen ve kalan', 'white');
}

/** 5. The study: what you own hangs on the wall. The large picture is on the right, for once. */
function study() {
    const window = [36, 476, 1248, 2024], wide = 736, high = wide * window[3] / window[2];
    let a = line('M576 880L828 742L1080 880', 'derin', 12) + dot(828, 742, 22);
    a += box(420, 850, 816, high + 96, 'su', 16, 18) + box(444, 874, 768, high + 48, 'white', 6, 11) + screen('yatirim', 460, 898, wide, { window, r: 4, frame: 0 });
    ['hisse', 'fon', 'altin'].forEach((name, i) => { const y = 850 + i * 358; a += line(`M158 ${y + 6}L224 ${y - 44}L290 ${y + 6}`, 'derin', 9) + dot(224, y - 44, 11) + box(100, y, 248, 248, i === 1 ? 'uzak' : 'su', 12, 16) + box(132, y + 32, 184, 184, 'white', 6, 10) + symbol(name, 224, y + 124, 138); });
    const top = 2410;
    a += line(`M180 ${top + 40}V${FLOOR - 12}M1140 ${top + 40}V${FLOOR - 12}`, 'derin', 44) + line(`M180 ${top + 40}V${FLOOR - 12}M1140 ${top + 40}V${FLOOR - 12}`, 'white', 14) + box(84, top, 1152, 58, 'white', 12);
    a += plant(224, top, 1.02, 'sig') + tea('tea5', 560, top, 1) + books(816, top - 4);
    return a + caption('Hisse, fon|ve altın', 'Fiyatları sen yaz, getirini gör');
}

/** 6. Night: the door is locked, the months hang on it, and the modem's cable lies on the floor. */
function night() {
    let a = box(72, 770, 836, FLOOR - 770, 'enDip', 8, 14, 'kum') + box(108, 806, 764, FLOOR - 806, 'su', 4, 14, 'kum') + line(`M40 ${FLOOR}H940`, 'derin', 15);
    a += box(92, 1010, 32, 104, 'kum', 8, 11) + box(92, 2290, 32, 104, 'kum', 8, 11) + box(168, 2442, 644, 108, 'su', 10, 13, 'derin');
    // the calendar
    const w = 652, window = [44, 806, 1232, 1646], high = w * window[3] / window[2], x = 490 - w / 2, y = 1030;
    a += line(`M330 934L490 860L650 934`, 'derin', 11) + dot(490, 860, 17);
    a += box(x + 22, y + 60, w - 44, high - 16, 'white', 8, 11) + box(x + 8, y + 40, w - 16, high - 18, 'white', 8, 11) + screen('aylar', x, y, w, { window, r: 8, frame: 12 }) + box(x - 12, 928, w + 24, 104, 'sig', 16, 13);
    a += Array.from({ length: 9 }, (_, i) => line(`M${n(x + 46 + i * (w - 92) / 8)} 996v64`, 'derin', 24) + line(`M${n(x + 46 + i * (w - 92) / 8)} 996v64`, 'white', 9)).join('');
    // the lock, and the key on its hook: nobody comes in
    a += box(764, 1976, 84, 236, 'kum', 18, 13, 'derin') + box(614, 2010, 196, 44, 'kum', 22, 13, 'derin') + dot(806, 2122, 17) + fill('M797 2126h18l7 46h-32z', 'derin');
    a += ring(502, 2068, 34, 'derin', 34) + ring(502, 2068, 34, 'kum', 15) + line('M502 2106V2228M502 2182h32M502 2218h32', 'derin', 36) + line('M502 2106V2228M502 2182h32M502 2218h32', 'kum', 16) + dot(502, 2046, 15);
    // the cat waits there as well
    a += keep('cat', 196, FLOOR - 366, 380, 366, cat(304, FLOOR - 4, 1.04, { tail: LIES }));
    // the window
    a += box(966, 800, 264, 350, 'enDip', 16, 16, 'kum') + line('M1098 808V1142M974 956H1222', 'kum', 11) + dot(1160, 882, 30, 'kum') + line('M1022 868h0.1M1046 1040h0.1M1152 1020h0.1M1182 1092h0.1', 'kum', 13) + box(946, 1142, 304, 38, 'su', 10, 13, 'kum');
    // everybody is home: a coat and an umbrella
    a += box(946, 1290, 304, 40, 'su', 12, 13, 'kum') + line('M1034 1330v30M1190 1330v22', 'kum', 15);
    a += group(drawn('M984 1386C1006 1352 1042 1352 1064 1386L1120 1424L1108 1640H1072V1750H976V1640H940L928 1424Z', 'gol', 13, 'kum') + line('M976 1640V1484M1072 1640V1484M1024 1390V1746M1002 1380L1024 1414L1046 1380', 'kum', 10) + dot(1042, 1508, 8, 'kum') + dot(1042, 1580, 8, 'kum'), { x: 18, y: 0 });
    a += line('M1210 1680V1360a20 20 0 0 0 -40 0v14', 'kum', 13) + drawn('M1178 1438Q1210 1408 1242 1438L1220 1668H1200Z', 'sig', 13, 'kum');
    // the modem; its cable isn't in the wall
    a += line('M1012 2130C970 2230 1066 2300 1008 2420C970 2500 990 2572 1066 2570', 'kum', 15) + box(946, 2096, 304, 42, 'su', 10, 13, 'kum') + line('M1006 1994V1896M1182 1994V1896', 'kum', 16) + box(970, 1992, 250, 98, 'enDip', 24, 14, 'kum') + [1052, 1095, 1138].map((v) => ring(v, 2042, 11, 'kum', 8)).join('');
    a += line('M1080 2552L1124 2530', 'kum', 12) + box(1062, 2548, 96, 44, 'white', 8, 11, 'derin') + line('M1120 2560v20M1133 2560v20M1146 2560v20', 'derin', 6) + box(1112, 2290, 124, 124, 'kum', 22, 13, 'derin') + fill('M1140 2326h68v40h-17v18h-34v-18h-17z', 'derin');
    return a + caption('Yazdıkların|evde kalır', 'Uygulama internete bağlanmaz', 'white');
}

/* ------------------------------------------------------------------ strip */

const WALLS = ['sig', 'kum', 'sig', 'derin', 'kum', 'dip'];
/** The pipe under the floor: it crosses every seam, and its joints sit in the walls. */
function underfloor() {
    let a = rect(-60, FLOOR, END + 120, H - FLOOR + 60, 'enDip') + rect(-60, PIPE - 48, END + 120, 96, 'derin') + rect(-60, PIPE - 34, END + 120, 68, 'su') + line(`M-60 ${PIPE - 16}H${END + 60}`, 'uzak', 9);
    for (let x = 430; x < END; x += 690) a += box(x, PIPE - 62, 52, 124, 'su', 10, 14, 'derin');
    a += rect(-60, FLOOR, END + 120, BOARD, 'kum') + line(`M-60 ${FLOOR}H${END + 60}M-60 ${FLOOR + BOARD}H${END + 60}`, 'derin', 15);
    for (let x = 150; x < END; x += 276) a += line(`M${x} ${FLOOR}v${BOARD}`, 'derin', 9);
    return a;
}

export default function rooms() {
    reset();
    let a = WALLS.map((c, i) => rect(i ? i * PITCH - GAP / 2 : -60, -60, PITCH + 60, H + 120, c)).join('') + underfloor();
    a += [front, livingRoom, kitchen, pantry, study, night].map((room, i) => inPanel(i, room)).join('');
    // the walls, cut through, from the ceiling to the floor; in front of the house the roof ends the first one
    for (let i = 0; i < PANELS - 1; i += 1) a += rect(i * PITCH + W - (i ? 24 : 0), -60, GAP + (i ? 48 : 24), FLOOR + 60, 'derin');
    a += rect((PANELS - 1) * PITCH + W - 24, -60, 84, FLOOR + 60, 'derin');
    return strip(PANELS, a);
}
