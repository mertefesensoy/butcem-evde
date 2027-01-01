/** Draft A, "Damlaya damlaya": one lake through all panels; it rises from panel to panel until it reaches the goal line. */
import { SYMBOLS } from '../../art/symbols.mjs';
import { W, H, PITCH, n, fill, line, dot, rect, box, group, text, caption, screen, rings, column, wallet, house, jetty, bowl, flow, strip, reset, color } from './kit.mjs';

const at = (panel, x) => panel * PITCH + x;
/** The goal's phone: its water line is the lake's, its dotted line the strip's. Both measured in the capture. */
const GOAL = { x: 300, y: 790, w: 920, water: 1597, top: 453 };
const k = GOAL.w / W;
export const LEVELS = [2360, GOAL.y + GOAL.water * k, 1700, 1500, 1310, GOAL.y + (GOAL.top + 12) * k];
/** Where the swell between panel i and i + 1 begins and ends. */
const SWELLS = [[1330, at(1, 292)], [at(1, 1250), at(2, 420)], [at(2, 1180), at(3, 420)], [at(3, 1100), at(4, 380)], [at(4, 1180), at(5, 330)]];
const END = at(5, W) + 60;

const surfacePath = () => {
    let d = `M-60 ${n(LEVELS[0])}`;
    SWELLS.forEach(([a, b], i) => { const m = (a + b) / 2; d += `H${n(a)}C${n(m)} ${n(LEVELS[i])} ${n(m)} ${n(LEVELS[i + 1])} ${n(b)} ${n(LEVELS[i + 1])}`; });
    return d;
};
/** The same curve as a function: the height of the water at x. */
export function surface(x) {
    for (let i = 0; i < SWELLS.length; i += 1) {
        const [a, b] = SWELLS[i];
        if (x <= a) return LEVELS[i];
        if (x < b) {
            let lo = 0, hi = 1;
            for (let j = 0; j < 30; j += 1) { const t = (lo + hi) / 2, u = (x - a) / (b - a); if (1.5 * t * (1 - t) + t * t * t < u) lo = t; else hi = t; }
            return LEVELS[i] + (LEVELS[i + 1] - LEVELS[i]) * (3 * lo * lo - 2 * lo * lo * lo);
        }
    }
    return LEVELS[5];
}
const depth = (part, swing) => {
    const pts = [];
    for (let x = -60, i = 0; x < END + 460; x += 460, i += 1) { const y = surface(Math.min(x, END)); pts.push([x, y + (H - y) * part + (i % 2 ? swing : -swing)]); }
    return `M${n(pts[0][0])} ${n(pts[0][1])}${flow(pts)}V${H + 60}H-60Z`;
};
/** The far bank: round hills that stand on the water wherever it is, as in the app. */
function bank() {
    const tops = [[-100, 420, 150], [620, 460, 200], [1400, 430, 120], [1930, 420, 128], [2560, 440, 104], [3250, 480, 190], [3980, 420, 150], [4620, 470, 200], [5330, 460, 150], [6050, 500, 205], [6800, 440, 150], [7500, 460, 190], [8230, 440, 160]];
    let d = `M-60 ${n(surface(-60) + 40)}`;
    for (let x = -60; x <= END; x += 20) d += `L${n(x)} ${n(surface(x) - Math.max(10, ...tops.map(([c, w, h]) => h * (1 - ((x - c) / w) ** 2))))}`;
    for (let x = END; x >= -60; x -= 20) d += `L${n(x)} ${n(surface(x) + 40)}`;
    return `${d}Z`;
}
/** One of the app's own symbols in a bubble. */
const bubble = (name, x, y, r, tint) => dot(x, y, r, 'kum') + group(line(SYMBOLS[name].lines.join(''), 'derin', 1.8) + dot(SYMBOLS[name].bead[0], SYMBOLS[name].bead[1], SYMBOLS[name].bead[2] ?? 2.1, tint), { x: x - r * 0.62, y: y - r * 0.62, size: r * 1.24 / 24 });

export default function damla() {
    reset();
    let a = rect(-60, -60, END + 120, H + 120, 'sig') + fill(bank(), 'uzak');
    a += `<path d="M-60 ${n(GOAL.y + GOAL.top * k + 1)}H${END}" fill="none" stroke="${color('derin')}" stroke-width="7" stroke-dasharray="0.1 20" stroke-linecap="round"/>`;
    // the near bank with the house, where the lake is still low
    a += fill('M-60 1290C120 1215 430 1200 640 1290C830 1372 905 1590 1010 1930C1070 2120 1130 2270 1210 2450H-60Z', 'kum') + line('M520 1298C650 1330 720 1330 800 1430', 'derin', 9) + house(376, 1290, 0.95);
    // the other bank, where it is full
    a += fill(`M${at(5, 760)} ${LEVELS[5] + 40}C${at(5, 860)} 1010 ${at(5, 960)} 965 ${at(5, 1120)} 960C${at(5, 1220)} 958 ${at(5, 1290)} 966 ${END} 975V${LEVELS[5] + 40}Z`, 'kum') + house(at(5, 1092), 972, 0.56, { lit: true });
    a += wallet(at(2, 186), surface(at(2, 186)) - 58, 6.9, -17) + wallet(at(5, 236), LEVELS[5] - 48, 6.4, -6);
    a += fill(`${surfacePath()}H${END}V${H + 60}H-60Z`, 'derin') + fill(depth(0.42, 46), 'dip') + fill(depth(0.78, 34), 'enDip');
    a += jetty(at(5, 470), 1046, 470, 250, 3) + line(`M${at(5, 372)} 1046C${at(5, 400)} 1110 ${at(5, 470)} 1110 ${at(5, 510)} 1060`, 'kum', 9);
    a += rings(1130, 2510, [110, 320, 620, 1000, 1460, 2000], 'su', 0.16, 20) + dot(1130, 1560, 112);
    a += screen('ozet', 100, 1440, 800) + caption(0, 'Evinin bütçesi|bir arada', 'Gelir, gider, borç ve yatırım');
    a += screen('damla', at(1, GOAL.x), GOAL.y, GOAL.w) + caption(1, 'Damlaya damlaya|göl olur', 'Hedefine para ekledikçe su yükselir');
    // the month: its result breaks out of the phone
    a += screen('ay', at(2, 404), 860, 820) + screen('ay', at(2, 268), 1120, 984, { window: [62, 454, 1198, 367], r: 74, frame: 16 });
    a += caption(2, 'Bu ay elinde|ne kaldı?', 'Gelirinden giderin çıkınca kalan');
    a += screen('borc', at(3, 100), 860, 840);
    [[1136, 1560, 138, 4, 9], [1120, 1990, 126, 2, 6], [1140, 2390, 132, 11, 24]].forEach(([x, y, r, paid, all]) => { a += bowl(at(3, x), y, r, paid / all, 'sig', 'kum', 'dip') + text(`${paid}/${all}`, at(3, x), y + r + 88, 84, 'white', { anchor: 'middle' }); });
    a += caption(3, 'Kaç taksit|kaldı?', 'Her borçta ödenen ve kalan');
    a += screen('yatirim-koyu', at(4, 388), 860, 840) + bubble('hisse', at(4, 200), 1530, 124, 'yatirim') + bubble('altin', at(4, 184), 1930, 112, 'yatirim') + bubble('fon', at(4, 206), 2320, 120, 'yatirim');
    a += caption(4, 'Hisse, fon|ve altın', 'Fiyatını yaz, getirini gör');
    a += screen('kilit', at(5, 270), 1250, 740) + caption(5, 'Yazdıkların|evde kalır', 'Uygulama internete bağlanmaz');
    return strip(6, a);
}
