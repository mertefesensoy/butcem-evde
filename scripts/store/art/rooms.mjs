/**
 * rooms.mjs: the App Store pictures, "Evin içi". The owner chose this composition out of three on 1 January 2027.
 *
 * The house is cut open. Every panel is a room, the gap between two panels is the wall, and every screen is a thing in
 * its room: the front door, the window over the lake, a page on the fridge, the pantry's cupboard, a picture on the
 * wall, and the door again at night, from inside. One water pipe runs under all rooms and crosses every seam.
 *
 * True numbers: the jars are 4/9, 2/6 and 11/24 full and the bowl in the kitchen 36.6%, as in the captures beside them.
 * The lake outside the window stands where it stands inside the phone.
 */
import { SYMBOLS } from '../../art/symbols.mjs';
import { W, H, PITCH, GAP, n, color, fill, line, drawn, dot, rect, box, group, caption, label, keep, screen, wallet, bowl, inPanel, strip, reset } from './kit.mjs';

export const PANELS = 6;
/** Top of the floor, its thickness, and the middle of the pipe under it. */
const FLOOR = 2540, BOARD = 64, PIPE = 2738;
const END = (PANELS - 1) * PITCH + W;
/** Figures of the sample that are drawn outside a capture. check.mjs compares them with MoneyCore's. */
export const FIGURES = { paid: [[4, 9], [2, 6], [11, 24]], savings: 36.6 };

const ring = (x, y, r, c = 'kum', w = 15, inside = 'none') => `<circle cx="${n(x)}" cy="${n(y)}" r="${n(r)}" fill="${color(inside)}" stroke="${color(c)}" stroke-width="${n(w)}"/>`;
const clip = (id, shape, art) => `<clipPath id="${id}">${shape}</clipPath><g clip-path="url(#${id})">${art}</g>`;

const plant = (x, y, k = 1, pot = 'su', leaf = 'uzak') => group(
    line('M0 -150V-330') + drawn('M0 -230C0 -300 -60 -340 -140 -336C-140 -262 -84 -224 0 -230Z', leaf) + drawn('M0 -280C0 -356 62 -404 152 -396C150 -318 88 -272 0 -280Z', leaf) + drawn('M0 -330C-10 -400 20 -452 70 -478C96 -420 66 -350 0 -330Z', leaf)
    + drawn('M-66 -122H66L50 0H-50Z', pot) + drawn('M-82 -156H82V-116H-82Z', pot), { x, y, size: k });
/** A glass of tea on its saucer. */
const tea = (x, y, k = 1) => group(drawn('M-46 -132C-46 -92 -25 -80 -25 -58C-25 -40 -42 -32 -42 -12H42C42 -32 25 -40 25 -58C25 -80 46 -92 46 -132Z', 'white', 11)
    + fill('M-37 -104C-34 -84 -17 -76 -17 -58C-17 -40 -30 -32 -34 -18H34C30 -32 17 -40 17 -58C17 -76 34 -84 37 -104Z', 'su') + drawn('M-76 -14H76L58 8H-58Z', 'white', 11), { x, y: y - 6, size: k });
/** The cat, from behind: it has heard the drop. Its seat is at y = 0. */
const cat = (x, y, k = 1) => group(
    line('M72 -26C150 -30 176 24 150 84C136 118 150 146 176 150', 'derin', 62) + line('M72 -26C150 -30 176 24 150 84C136 118 150 146 176 150', 'white', 34)
    + drawn('M-96 0C-128 -96 -84 -176 -52 -206H52C84 -176 128 -96 96 0Z')
    + drawn('M-82 -232C-96 -288 -92 -326 -82 -346C-62 -340 -42 -322 -30 -304H30C42 -322 62 -340 82 -346C92 -326 96 -288 82 -232C66 -186 -66 -186 -82 -232Z')
    + line('M-22 -250v34M0 -256v40M22 -250v34M-96 -70c22 -4 34 -12 42 -22M96 -70c-22 -4 -34 -12 -42 -22', 'derin', 10), { x, y, size: k });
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

/** 1. In front of the house: the phone is its door. */
function front() {
    let a = box(930, 650, 116, 260, 'white', 6) + box(912, 626, 152, 50, 'su', 8);
    a += fill(`M640 690L1400 1130V${FLOOR}H-80V1107Z`, 'white');
    for (let y = 1010; y < FLOOR; y += 118) { const half = (y - 690) * 1.72; a += line(`M${n(Math.max(-60, 640 - half + 60))} ${y}H${n(Math.min(W + 30, 640 + half - 60))}`, 'kum', 10); }
    const roof = `M-90 1113L618 704Q640 691 662 704L${W + 60} 1085`;
    a += line(roof, 'derin', 112) + line(roof, 'su', 80) + line('M70 1020l46 -27M216 936l46 -27M362 851l46 -27M508 767l46 -27M772 767l-46 -27M918 851l-46 -27M1064 936l-46 -27M1210 1020l-46 -27', 'derin', 10);
    // the mark in the round window: the drop has just landed
    a += clip('attic', '<circle cx="640" cy="930" r="92"/>', rect(540, 830, 200, 200, 'sig') + group(`<path fill="${color('gol')}" d="M0 69H100V110H0ZM43.8 44.2A6.2 6.2 0 0 1 56.2 44.2C56.2 56 62 69.3 90 69.3H10C38 69.3 43.8 56 43.8 44.2Z"/>` + dot(50, 23, 8.6, 'gol'), { x: 540, y: 826, size: 2 })) + ring(640, 930, 92, 'derin', 18);
    // the door
    a += box(286, 1084, 748, FLOOR - 1084 + 10, 'su', 54, 18) + screen('ozet', 342, 1130, 636, { frame: 14 });
    a += box(272, 1380, 30, 96, 'kum', 8, 11) + box(272, 2120, 30, 96, 'kum', 8, 11) + ring(1008, 1840, 22, 'derin', 11, 'kum');
    a += line('M165 1262v66') + drawn('M108 1334H222L200 1470H130Z', 'sig') + drawn('M92 1334L165 1276L238 1334Z', 'su') + dot(165, 1494, 24);
    a += box(1094, 1392, 156, 190, 'su', 18) + line('M1124 1450h96', 'kum', 16) + drawn('M1112 1392V1330H1204V1392', 'white', 12) + line('M1134 1356h46', 'su', 10) + line('M1172 1582v62', 'derin', 15);
    a += box(196, FLOOR - 26, 928, 60, 'white', 12) + box(132, FLOOR + 30, 1056, 66, 'white', 12);
    a += plant(152, FLOOR - 2, 1.02) + keep('wallet', 1010, FLOOR - 180, 222, 196, wallet(1120, FLOOR - 76, 4.1, 7));
    a = clip('outside', `<rect x="-60" y="-60" width="${W + 60 + GAP / 2}" height="${H + 120}"/>`, a);
    return a + caption('Evinin bütçesi|bir arada', 'Gelir, gider, borç ve yatırım');
}

/** 2. The window over the lake: the phone is its middle part, and the lake goes on beside it. */
const GOAL = { x: 246, y: 812, w: 828, water: 1597, top: 453, cut: 2215 };
function livingRoom() {
    const k = GOAL.w / W, water = GOAL.y + GOAL.water * k, sill = GOAL.y + GOAL.cut * k;
    const far = (x, s) => group(fill('M-20 20V-60C30 -110 90 -104 150 -44V20Z', 'uzak'), { x, y: water, sx: s });
    let a = box(84, GOAL.y - 24, 1152, sill - GOAL.y + 40, 'su', 12, 18);
    a += clip('lake', `<rect x="112" y="${GOAL.y}" width="1096" height="${n(sill - GOAL.y)}"/>`, rect(100, GOAL.y, 1120, 1600, 'sig') + far(112, 1) + far(1208, -1) + rect(100, water, 1120, 900, 'derin')
        + line(`M112 ${n(GOAL.y + (GOAL.top + 1) * k)}H1208`, 'derin', 6, ' stroke-dasharray="0.1 15"')
        + fill(`M100 ${n(water + 262)}C160 ${n(water + 232)} 200 ${n(water + 236)} 250 ${n(water + 256)}V2400H100Z`, 'dip') + fill(`M1060 ${n(water + 250)}C1120 ${n(water + 240)} 1170 ${n(water + 262)} 1220 ${n(water + 300)}V2400H1060Z`, 'dip'));
    a += screen('damla', GOAL.x, GOAL.y, GOAL.w, { window: [0, 0, W, GOAL.cut], r: 4, frame: 16, edge: 'su' }) + line(`M${GOAL.x - 20} ${GOAL.y}V${n(sill)}M${GOAL.x + GOAL.w + 20} ${GOAL.y}V${n(sill)}`, 'derin', 9);
    const curtain = (x, s) => group(drawn('M0 0H186C182 330 166 640 78 900H-12Z', 'uzak') + line('M62 22C60 340 44 640 20 880M124 22C120 340 98 620 50 880', 'derin', 9)
        + drawn('M-12 930H78C108 1120 126 1330 134 1506H-26Z', 'uzak') + line('M22 960C28 1140 36 1330 40 1490M54 960C72 1140 82 1330 88 1490', 'derin', 9) + box(-30, 888, 126, 54, 'white', 24), { x, y: 752, sx: s });
    a += curtain(52, 1) + curtain(1268, -1) + line('M52 742H1268', 'derin', 30) + line('M52 742H1268', 'su', 8) + dot(52, 742, 29) + dot(1268, 742, 29);
    // what stands on the sill, in front of the deep water, where the screen shows nothing
    a += box(64, sill, 1192, 60, 'white', 12) + plant(206, sill, 0.66, 'sig') + keep('wallet', 336, sill - 206, 270, 210, wallet(470, sill - 84, 5, -6)) + keep('cat', 710, sill - 310, 280, 440, cat(826, sill + 4, 0.9)) + tea(1096, sill, 1.25);
    // the radiator under it, fed by the pipe
    a += line(`M1080 2460H1150V${PIPE - 70}`, 'derin', 48) + line(`M1080 2460H1150V${PIPE - 70}`, 'kum', 20) + box(1116, PIPE - 76, 68, 42, 'su', 10, 14);
    a += Array.from({ length: 11 }, (_, i) => box(240 + i * 76, sill + 92, 76, 190, 'white', 30)).join('');
    return a + caption('Damlaya damlaya|göl olur', 'Hedefine para ekledikçe su yükselir');
}

/** 3. The kitchen: the month hangs on the fridge, and the tap drips into the bowl of the savings rate. */
function kitchen() {
    let a = '';
    for (let y = 690; y < FLOOR; y += 150) a += line(`M-30 ${y}H${W + 30}`, 'uzak', 8);
    for (let x = 60; x < W; x += 150) a += line(`M${x} 690V${FLOOR}`, 'uzak', 8);
    a += box(150, FLOOR - 40, 120, 50, 'derin', 8) + box(750, FLOOR - 40, 120, 50, 'derin', 8);
    a += box(72, 744, 876, FLOOR - 744 - 26, 'white', 72, 20) + line('M72 956H948', 'derin', 18) + line('M892 824v72M892 1020v250', 'derin', 22);
    a += screen('ay', 108, 1052, 738, { window: [0, 414, W, 1972], r: 10, frame: 11, turn: -1.6 });
    a += ring(290, 1052, 34, 'derin', 11, 'su') + ring(656, 1042, 34, 'derin', 11, 'su');
    // a child's picture of the house
    a += group(box(0, 0, 206, 176, 'kum', 6, 10) + line('M44 92L102 42L160 92M62 86V144H142V86M92 144V112h22v32', 'su', 9) + line('M20 150h166', 'su', 7) + dot(168, 38, 11, 'su'), { x: 626, y: 2264, turn: 5 }) + ring(742, 2272, 24, 'derin', 10, 'gol');
    a += line(`M1176 1492V1330H${W + 30}`, 'derin', 58) + line(`M1176 1492V1330H${W + 30}`, 'kum', 28);
    a += drawn('M1084 1606V1560Q1084 1492 1152 1492H1262V1566H1160V1606Z', 'kum') + box(1146, 1440, 60, 56, 'su', 8, 13) + box(1106, 1404, 140, 38, 'su', 16, 13);
    a += dot(1122, 1704, 36) + bowl(1122, 1950, 138, FIGURES.savings / 100) + box(980, 2122, 360, FLOOR - 2122 - 20, 'su', 8, 18) + box(956, 2082, 400, 60, 'white', 12, 18);
    a += box(1006, 2196, 232, 116, 'kum', 14, 13) + label(`%${String(FIGURES.savings).replace('.', ',')}`, 1122, 2277, 68, 232) + line('M1060 2396h124', 'derin', 18);
    return a + caption('Bu ay elinde|ne kaldı?', 'Gelirinden giderin çıkınca kalan');
}

/** 4. The pantry: the phone is the cupboard's door, every debt is a jar. */
function pantry() {
    let a = line('M1092 -80V856', 'kum', 12) + drawn('M984 944C984 876 1030 846 1092 846S1200 876 1200 944Z', 'su', 14, 'kum') + dot(1092, 976, 26, 'kum');
    a += line(`M150 ${FLOOR - 30}v26M780 ${FLOOR - 30}v26`, 'kum', 44) + box(72, 812, 786, FLOOR - 812 - 34, 'su', 16, 14, 'kum') + box(44, 770, 842, 60, 'su', 12, 14, 'kum');
    a += screen('borc', 126, 872, 678, { frame: 14 }) + box(126, 2384, 678, 88, 'su', 10, 12, 'derin') + dot(465, 2428, 17, 'derin');
    FIGURES.paid.forEach(([paid, all], i) => {
        const y = [1394, 1884, 2374][i];
        a += line(`M944 ${y + 36}v50M1240 ${y + 36}v50`, 'kum', 14) + box(920, y, 344, 40, 'su', 8, 14, 'kum') + jar(`jar${i}`, 1092, y - 8, paid / all)
            + box(984, y + 26, 216, 100, 'kum', 14, 12, 'derin') + label(`${paid}/${all}`, 1092, y + 99, 66, 216);
    });
    return a + caption('Kaç taksit|kaldı?', 'Her borçta ödenen ve kalan', 'white');
}

/** 5. The study: what you own hangs on the wall. */
function study() {
    let a = line('M240 880L492 742L744 880', 'derin', 12) + dot(492, 742, 22);
    a += box(84, 850, 816, 1295, 'su', 16, 18) + box(108, 874, 768, 1247, 'white', 6, 11) + screen('yatirim', 124, 898, 736, { window: [0, 330, W, 2150], r: 4, frame: 0 });
    ['hisse', 'fon', 'altin'].forEach((name, i) => { const y = 850 + i * 318; a += line(`M1030 ${y + 6}L1096 ${y - 44}L1162 ${y + 6}`, 'derin', 9) + dot(1096, y - 44, 11) + box(972, y, 248, 248, i === 1 ? 'uzak' : 'su', 12, 16) + box(1004, y + 32, 184, 184, 'white', 6, 10) + symbol(name, 1096, y + 124, 138); });
    a += line(`M180 2400V${FLOOR}M1140 2400V${FLOOR}`, 'derin', 44) + line(`M180 2400V${FLOOR}M1140 2400V${FLOOR}`, 'white', 14) + box(84, 2360, 1152, 58, 'white', 12);
    a += box(150, 2306, 300, 54, 'su', 8, 13) + box(176, 2254, 250, 52, 'kum', 8, 13) + tea(610, 2360, 1.05) + plant(1096, 2360, 1.06, 'sig');
    return a + caption('Hisse, fon|ve altın', 'Fiyatını yaz, getirini gör');
}

/** 6. Night: the door is locked, and the modem isn't plugged in. */
function night() {
    let a = box(72, 776, 820, FLOOR - 776 + 10, 'su', 54, 16, 'kum') + screen('kilit', 120, 830, 686, { frame: 14 }) + ring(850, 1620, 20, 'derin', 11, 'kum');
    a += line('M264 2424h434', 'derin', 30) + line('M264 2424h434', 'kum', 8);
    a += box(968, 812, 248, 268, 'enDip', 16, 16, 'kum') + line('M1092 820V1072M976 946H1208', 'kum', 11) + dot(1158, 880, 30, 'kum') + line('M1020 880h0.1M1036 1016h0.1M1150 1010h0.1', 'kum', 13) + box(946, 1072, 292, 36, 'su', 10, 13, 'kum');
    a += box(1000, 1222, 184, 46, 'su', 14, 13, 'kum') + line('M1092 1268v34', 'kum', 13) + ring(1092, 1348, 42, 'kum', 18) + line('M1092 1392v146M1092 1470h44M1092 1526h44', 'kum', 20);
    a += box(990, 1668, 204, 204, 'kum', 44, 14, 'derin') + ring(1092, 1770, 62, 'derin', 11, 'white') + dot(1066, 1770, 13) + dot(1118, 1770, 13);
    // the plug points at the socket and hangs free
    a += line('M1092 2104C1092 2204 1182 2176 1178 2262C1174 2346 1092 2322 1092 2424', 'kum', 18);
    a += line('M1066 1996v-52M1118 1996v-52', 'kum', 17) + drawn('M1038 1996H1146V2052C1146 2092 1122 2110 1092 2110S1038 2092 1038 2052Z', 'su', 14, 'kum');
    a += line('M990 2434V2316M1216 2434V2316', 'kum', 17) + box(950, 2430, 306, 104, 'enDip', 26, 15, 'kum') + [1049, 1103, 1157].map((x) => ring(x, 2482, 12, 'kum', 8)).join('');
    return a + caption('Yazdıkların|evde kalır', 'Uygulama internete bağlanmaz', 'white');
}

/* ------------------------------------------------------------------ strip */

const WALLS = ['sig', 'kum', 'sig', 'derin', 'kum', 'dip'];
/** The pipe under the floor: it crosses every seam, and its joints sit in the walls. */
function underfloor() {
    let a = rect(-60, FLOOR, END + 120, H - FLOOR + 60, 'enDip') + rect(-60, PIPE - 48, END + 120, 96, 'derin') + rect(-60, PIPE - 34, END + 120, 68, 'su') + line(`M-60 ${PIPE - 8}H${END + 60}`, 'sig', 12, ' stroke-dasharray="230 70 90 60"');
    for (let x = 430; x < END; x += 690) a += box(x, PIPE - 62, 52, 124, 'su', 10, 14, 'derin');
    a += rect(-60, FLOOR, END + 120, BOARD, 'kum') + line(`M-60 ${FLOOR}H${END + 60}M-60 ${FLOOR + BOARD}H${END + 60}`, 'derin', 15);
    for (let x = 150; x < END; x += 276) a += line(`M${x} ${FLOOR}v${BOARD}`, 'derin', 9);
    return a;
}

export default function rooms() {
    reset();
    let a = WALLS.map((c, i) => rect(i ? i * PITCH - GAP / 2 : -60, -60, PITCH + 60, H + 120, c)).join('') + underfloor();
    a += [front, livingRoom, kitchen, pantry, study, night].map((room, i) => inPanel(i, room)).join('');
    // the walls, cut through; the first one is the outer wall, under the roof
    for (let i = 0; i < PANELS - 1; i += 1) a += rect(i * PITCH + W - 24, i ? -60 : 1140, GAP + 48, FLOOR + 60 + (i ? 0 : -1200), 'derin');
    return strip(PANELS, a);
}
