/** Draft C, "Çamaşır ipi": the screens hang on the washing line beside the lake, and what drips from the wallet feeds it. */
import { W, H, PITCH, n, fill, line, drawn, dot, rect, box, group, text, caption, screen, rings, hills, wallet, house, jetty, flow, strip, reset } from './kit.mjs';

const at = (panel, x) => panel * PITCH + x;
const END = at(5, W) + 60, LAKE = 2230;
/** The line: it hangs between its posts as a rope does. */
const POSTS = [[-120, 740], [at(1, 1350), 790], [at(3, 1350), 790], [END + 100, 740]];
const SAG = [62, 66, 62];
export function rope(x) {
    for (let i = 0; i < POSTS.length - 1; i += 1) {
        const [[a, ya], [b, yb]] = [POSTS[i], POSTS[i + 1]];
        if (x <= b) { const u = (x - a) / (b - a); return ya + (yb - ya) * u + SAG[i] * 4 * u * (1 - u); }
    }
    return POSTS.at(-1)[1];
}
const ropePath = () => { let d = `M-120 ${n(rope(-120))}`; for (let x = -100; x <= END + 90; x += 20) d += `L${x} ${n(rope(x))}`; return d; };
/** A wooden peg that holds something on the line. */
const peg = (x, dy = 0) => group(box(-17, -46, 34, 104, 'white', 10, 11) + line('M-17 -6h34', 'derin', 8), { x, y: rope(x) + dy });
/** A page of cloth: its lower edge moves in the wind. */
const cloth = (w, h) => `M0 0C${n(w * 0.3)} 16 ${n(w * 0.7)} 16 ${n(w)} 0C${n(w + 14)} ${n(h * 0.34)} ${n(w - 12)} ${n(h * 0.68)} ${n(w + 4)} ${n(h - 26)}C${n(w * 0.84)} ${n(h + 22)} ${n(w * 0.7)} ${n(h - 50)} ${n(w * 0.5)} ${n(h - 18)}C${n(w * 0.32)} ${n(h + 16)} ${n(w * 0.16)} ${n(h - 46)} -6 ${n(h - 12)}C10 ${n(h * 0.66)} -12 ${n(h * 0.34)} 0 0Z`;
const page = (name, x, w, window, turn = 0) => {
    const y = (rope(x + 60) + rope(x + w - 60)) / 2, slope = Math.atan2(rope(x + w - 60) - rope(x + 60), w - 120) * 180 / Math.PI;
    return screen(name, x, y - 4 - (w / 2) * Math.sin(slope * Math.PI / 180), w, { window, path: cloth, frame: 13, turn: slope + turn }) + peg(x + 76) + peg(x + w - 76);
};
const sock = (x, c, s = 1) => group(drawn('M-44 0H44V150C44 190 60 204 108 232C142 254 128 306 84 306C20 306 -44 270 -44 190Z', c) + line('M-44 42H44', 'derin', 10), { x, y: rope(x) + 12, sx: s }) + peg(x);
const shirt = (x, c) => group(drawn('M-92 0C-60 40 60 40 92 0L212 74L164 184L112 156V392H-112V156L-164 184L-212 74Z', c) + line('M0 32V392', 'derin', 9) + [110, 200, 290].map((y) => dot(20, y, 9)).join(''), { x, y: rope(x) + 14 }) + peg(x - 74) + peg(x + 74);
const towel = (x, w, h) => group(drawn(`M0 0H${w}V${h}H0Z`, 'kum') + line(`M0 ${h - 110}H${w}M0 ${h - 70}H${w}`, 'su', 14) + Array.from({ length: Math.floor(w / 26) }, (_, i) => line(`M${14 + i * 26} ${h}v24`, 'derin', 8)).join(''), { x, y: rope(x + w / 2) + 6 }) + peg(x + 24) + peg(x + w - 24);

export default function ip() {
    reset();
    let a = rect(-60, -60, END + 120, H + 120, 'sig');
    a += fill(hills(-60, END, LAKE, 300), 'uzak') + rect(-60, LAKE, END + 120, H, 'derin');
    a += fill(`M-60 2420${flow([[-60, 2420], [900, 2370], [1900, 2450], [2900, 2390], [3900, 2460], [4900, 2400], [5900, 2470], [6900, 2410], [8300, 2450]])}V${H + 60}H-60Z`, 'dip');
    // the near bank
    a += fill(`M-60 2040C160 2010 420 2040 600 2170C760 2290 900 2560 1000 2940H-60Z`, 'kum') + fill(`M${END} 2050C${END - 300} 2040 ${END - 620} 2120 ${END - 800} 2330C${END - 920} 2480 ${END - 960} 2700 ${END - 980} 2940H${END}Z`, 'kum');
    a += jetty(at(1, 1040), 2330, 620, 400, 3) + jetty(at(3, 1060), 2330, 620, 400, 3);
    [[1, 1330], [3, 1348]].forEach(([p, x]) => { a += box(at(p, x) - 22, 740, 44, 1600, 'white', 12) + drawn(`M${at(p, x) - 120} 800H${at(p, x) + 120}`, 'none', 30) + dot(at(p, x), 716, 30); });
    a += rings(at(1, 214), 2560, [90, 250, 480, 780, 1160, 1640], 'su', 0.17, 20);
    a += line(ropePath(), 'derin', 12);
    // 1. the house holds the line
    a += caption(0, 'Evinin bütçesi|bir arada', 'Gelir, gider, borç ve yatırım', { top: 262 });
    a += page('ozet', 400, 820, [0, 270, 1320, 2030], 0.6) + sock(150, 'su', 0.9) + sock(290, 'su', 0.9) + house(330, 2200, 0.84) + line('M420 2208C520 2240 560 2300 700 2330', 'derin', 9);
    // 2. the wallet hangs out to dry
    a += page('damla', at(1, 440), 800, [0, 110, 1320, 2150], -0.6) + group(wallet(0, 0, 6.6, 6), { x: at(1, 214), y: rope(at(1, 214)) + 146 }) + peg(at(1, 130)) + peg(at(1, 300));
    a += dot(at(1, 196), 1450, 46) + dot(at(1, 214), 1880, 62) + caption(1, 'Damlaya damlaya|göl olur', 'Hedefine para ekledikçe su yükselir', { top: 262 });
    a += page('ay', at(2, 104), 800, [0, 190, 1320, 2230], 0.8) + shirt(at(2, 1120), 'white') + caption(2, 'Bu ay elinde|ne kaldı?', 'Gelirinden giderin çıkınca kalan', { top: 262 });
    a += towel(at(3, 96), 270, 620) + page('borc', at(3, 430), 800, [0, 300, 1320, 2080], -0.8) + caption(3, 'Kaç taksit|kaldı?', 'Her borçta ödenen ve kalan', { top: 262 });
    a += page('yatirim', at(4, 104), 800, [0, 300, 1320, 2090], 0.6) + sock(at(4, 1040), 'kum') + sock(at(4, 1190), 'kum') + caption(4, 'Hisse, fon|ve altın', 'Fiyatını yaz, getirini gör', { top: 262 });
    a += page('kilit', at(5, 110), 800, [0, 620, 1320, 2060], -0.6) + caption(5, 'Yazdıkların|evde kalır', 'Uygulama internete bağlanmaz', { top: 262 });
    a += house(at(5, 1010), 2230, 0.82, { lit: true });
    return strip(6, a);
}
