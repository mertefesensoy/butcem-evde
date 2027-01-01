/** Draft B, "Evin içi": the house cut open. Every panel is a room, the gap between two panels is the wall, and every screen is a thing in the room. */
import { W, H, PITCH, GAP, n, fill, line, drawn, dot, rect, box, group, text, caption, screen, wallet, bowl, strip, reset, color } from './kit.mjs';

const at = (panel, x) => panel * PITCH + x;
const FLOOR = 2560;
const END = at(5, W);

const plant = (x, y, k = 1, pot = 'su') => group(drawn('M-70 -120H70L52 0H-52Z', pot) + drawn('M-84 -150H84V-112H-84Z', pot)
    + line('M0 -150V-330') + drawn('M0 -230C0 -300 -60 -340 -140 -336C-140 -262 -84 -224 0 -230Z', 'uzak') + drawn('M0 -280C0 -356 62 -404 152 -396C150 -318 88 -272 0 -280Z', 'uzak') + drawn('M0 -330C-10 -400 20 -452 70 -478C96 -420 66 -350 0 -330Z', 'uzak'), { x, y, size: k });
/** A glass of tea, as on every Turkish table. */
const tea = (x, y, k = 1) => group(drawn('M-44 -120C-44 -84 -24 -74 -24 -54C-24 -36 -40 -30 -40 -14H40C40 -30 24 -36 24 -54C24 -74 44 -84 44 -120Z', 'white', 11) + fill('M-34 -96C-32 -80 -17 -72 -17 -54C-17 -38 -28 -32 -32 -22H32C28 -32 17 -38 17 -54C17 -72 32 -80 34 -96Z', 'su') + drawn('M-72 -14H72L54 6H-54Z', 'white', 11), { x, y, size: k });
const jar = (x, y, part, label) => group(box(-120, -300, 240, 300, 'dip', 40, 13, 'kum') + (() => { const h = 274 * part; return `<clipPath id="jar${label.replace('/', '-')}"><rect x="-108" y="-288" width="216" height="276" rx="30"/></clipPath><g clip-path="url(#jar${label.replace('/', '-')})">${rect(-108, -12 - h, 216, h + 4, 'sig')}</g>`; })()
    + box(-96, -346, 192, 50, 'su', 12, 13, 'kum') + rect(-96, -190, 192, 104, 'kum', 14) + text(label, 0, -118, 84, 'derin', { anchor: 'middle' }), { x, y });

export default function ev() {
    reset();
    const room = (i, wall, floor) => rect(at(i, -GAP), -60, W + 2 * GAP, H + 120, wall) + rect(at(i, -GAP), FLOOR, W + 2 * GAP, H - FLOOR + 60, floor);
    const rooms = room(1, 'kum', 'su') + room(2, 'sig', 'kum') + room(3, 'derin', 'enDip') + room(4, 'kum', 'su') + room(5, 'dip', 'enDip');
    let a = room(0, 'sig', 'uzak');
    // 1. In front of the house: the phone is its door.
    a += rect(at(0, -60), 1010, W + 80, FLOOR - 1010, 'white');
    for (let y = 1150; y < FLOOR; y += 128) a += line(`M-60 ${y}H${W + 20}`, 'kum', 10);
    a += drawn(`M-80 1030L-80 900L120 690H${W - 120}L${W + 60} 890V1030Z`, 'su') + line(`M150 790h130M420 790h130M690 790h130M960 790h130M60 890h130M330 890h130M600 890h130M870 890h130M1140 890h110`, 'derin', 10) + box(-80, 1004, W + 160, 54, 'white', 8);
    a += box(330, 1168, 870, 1410, 'su', 60) + screen('ozet', 384, 1222, 762, { window: [0, 0, 1320, 2300], r: 60, frame: 14 }) + dot(1110, 1900, 30, 'kum') + line('M1110 1900h-2', 'derin', 12);
    a += line('M140 1290h46') + drawn('M102 1300H238L214 1440H126Z', 'sig') + dot(170, 1466, 26, 'derin') + plant(190, FLOOR + 30, 1.1);
    a += box(300, FLOOR - 4, 930, 62, 'white', 10) + box(240, FLOOR + 54, 1050, 62, 'white', 10) + wallet(1150, FLOOR - 96, 4.6, 8);
    a += caption(0, 'Evinin bütçesi|bir arada', 'Gelir, gider, borç ve yatırım', { top: 262 });

    a += rooms;
    [1, 4].forEach((i) => { a += line(`M${at(i, -40)} ${FLOOR + 110}H${at(i, W + 40)}M${at(i, -40)} ${FLOOR + 220}H${at(i, W + 40)}M${at(i, 260)} ${FLOOR}v110M${at(i, 900)} ${FLOOR}v110M${at(i, 560)} ${FLOOR + 110}v110M${at(i, 1160)} ${FLOOR + 110}v110`, 'derin', 9); });
    for (let x = at(2, -30); x < at(2, W + 60); x += 150) a += line(`M${x} ${FLOOR}v${H - FLOOR + 40}`, 'uzak', 9);
    a += line(`M${at(2, -30)} ${FLOOR + 150}H${at(2, W + 30)}`, 'uzak', 9);


    // 2. The window over the lake: the phone is its middle part.
    const g = { x: 300, y: 830, w: 720 }, k = g.w / W, water = g.y + 1597 * k, bottom = g.y + 2215 * k;
    a += box(at(1, 92), g.y, 1136, bottom - g.y, 'sig', 10, 30, 'su');
    a += `<clipPath id="pane"><rect x="${at(1, 107)}" y="${g.y + 15}" width="1106" height="${bottom - g.y - 30}"/></clipPath><g clip-path="url(#pane)">` + fill(`M${at(1, 90)} ${water + 10}V${water - 50}C${at(1, 150)} ${water - 110} ${at(1, 240)} ${water - 90} ${at(1, 320)} ${water - 40}V${water + 10}ZM${at(1, 980)} ${water + 10}V${water - 60}C${at(1, 1060)} ${water - 120} ${at(1, 1150)} ${water - 90} ${at(1, 1240)} ${water - 30}V${water + 10}Z`, 'uzak') + rect(at(1, 90), water, 1160, 900, 'derin') + '</g>';
    a += screen('damla', at(1, g.x), g.y, g.w, { window: [0, 0, 1320, 2215], r: 6, frame: 20, edge: 'su' });
    a += line(`M${at(1, 40)} 772H${at(1, 1280)}`, 'derin', 22) + dot(at(1, 40), 772, 26) + dot(at(1, 1280), 772, 26);
    const curtain = (x, s) => group(drawn('M0 0H250C244 420 214 760 92 1010C70 1180 74 1330 84 1420H-26Z', 'uzak') + line('M70 20C72 420 60 760 34 990M158 20C150 400 120 740 60 1000', 'derin', 8) + box(-34, 984, 142, 46, 'white', 20), { x, y: 786, sx: s });
    a += curtain(at(1, 62), 1) + curtain(at(1, 1258), -1);
    a += box(at(1, 50), bottom, 1220, 64, 'white', 10) + plant(at(1, 218), bottom, 0.85) + tea(at(1, 1096), bottom - 8, 1.5) + wallet(at(1, 640), bottom + 250, 6.6, -7);
    a += drawn(`M${at(1, 360)} ${FLOOR + 20}V${bottom + 352}H${at(1, 940)}V${FLOOR + 20}M${at(1, 300)} ${bottom + 340}H${at(1, 1000)}`, 'none', 22);
    a += caption(1, 'Damlaya damlaya|göl olur', 'Hedefine para ekledikçe su yükselir', { top: 262 });

    // 3. The kitchen: the month hangs on the fridge, the tap drips into a bowl.
    for (let y = 720; y < 2000; y += 160) a += line(`M${at(2, -30)} ${y}H${at(2, W + 30)}`, 'uzak', 8);
    for (let x = 90; x < W; x += 160) a += line(`M${at(2, x)} 720V2000`, 'uzak', 8);
    a += box(at(2, 76), 760, 860, FLOOR - 760 + 30, 'white', 70, 20) + line(`M${at(2, 76)} 1000H${at(2, 936)}M${at(2, 870)} 850v80M${at(2, 870)} 1080v230`, 'derin', 18);
    a += group(screen('ay', 0, 0, 690, { window: [0, 400, 1320, 2020], r: 16, frame: 10 }), { x: at(2, 146), y: 1120, turn: -2.4 }) + dot(at(2, 330), 1128, 40, 'su') + dot(at(2, 660), 1116, 40, 'gol');
    a += line(`M${at(2, 1180)} 1180v240`, 'derin', 56) + line(`M${at(2, 1180)} 1180v240`, 'kum', 26) + drawn(`M${at(2, 1040)} 1500V1450Q${at(2, 1040)} 1390 ${at(2, 1100)} 1390H${at(2, 1240)}V1466H${at(2, 1110)}V1500Z`, 'kum') + box(at(2, 1120), 1330, 120, 34, 'su', 14);
    a += dot(at(2, 1074), 1640, 38) + bowl(at(2, 1104), 1890, 156, 0.44, 'derin', 'halka', 'white') + box(at(2, 970), 2056, 420, FLOOR - 2056 + 30, 'su', 8, 18) + box(at(2, 946), 2030, 460, 60, 'white', 10, 18) + line(`M${at(2, 1180)} 2200v110`, 'derin', 18);
    a += caption(2, 'Bu ay elinde|ne kaldı?', 'Gelirinden giderin çıkınca kalan', { top: 262 });

    // 4. The pantry: every debt is a jar.
    a += line(`M${at(3, 1100)} -60V850`, 'kum', 12) + screen('borc', at(3, 90), 850, 770, { edge: 'su' });
    [[1400, 4, 9], [1960, 2, 6], [2520, 11, 24]].forEach(([y, paid, all]) => { a += box(at(3, 930), y, 440, 40, 'su', 8, 13, 'kum') + group(jar(0, 0, paid / all, `${paid}/${all}`), { x: at(3, 1100), y: y - 8 }); });
    a += fill(`M${at(3, 1000)} 930C${at(3, 1000)} 860 ${at(3, 1050)} 834 ${at(3, 1100)} 834S${at(3, 1200)} 860 ${at(3, 1200)} 930Z`, 'su') + dot(at(3, 1100), 958, 28, 'kum') + caption(3, 'Kaç taksit|kaldı?', 'Her borçta ödenen ve kalan', { c: 'white', top: 262 });

    // 5. The study: assets are a picture on the wall, above what grows.
    a += line(`M${at(4, 300)} 900L${at(4, 660)} 740L${at(4, 1020)} 900`, 'derin', 12) + dot(at(4, 660), 740, 24);
    a += box(at(4, 226), 880, 868, 1230, 'su', 20, 20) + screen('yatirim', at(4, 290), 944, 740, { window: [0, 330, 1320, 1968], r: 8, frame: 12 });
    a += box(at(4, 120), 2250, 1080, 54, 'white', 10) + line(`M${at(4, 220)} 2310V${FLOOR + 30}M${at(4, 1100)} 2310V${FLOOR + 30}`, 'derin', 24) + plant(at(4, 212), 2250, 0.66) + plant(at(4, 1130), 2250, 0.66, 'gol');
    a += box(at(4, 500), 2200, 300, 48, 'sig', 8) + box(at(4, 530), 2152, 250, 48, 'white', 8);
    a += caption(4, 'Hisse, fon|ve altın', 'Fiyatını yaz, getirini gör', { top: 262 });

    // 6. Night: locked, and the cable is out of the wall.
    a += box(at(5, 96), 800, 760, FLOOR - 800 + 30, 'su', 30, 20, 'kum') + screen('kilit', at(5, 130), 850, 692, { r: 40, frame: 12 });
    a += box(at(5, 980), 860, 240, 240, 'enDip', 14, 16, 'kum') + line(`M${at(5, 1100)} 860v240M${at(5, 980)} 980h240`, 'kum', 10) + dot(at(5, 1160), 920, 26, 'kum');
    a += line(`M${at(5, 1000)} 1390h210`, 'kum', 18) + line(`M${at(5, 1060)} 1400v60`, 'kum', 10) + `<circle cx="${at(5, 1060)}" cy="1500" r="40" fill="none" stroke="${color('kum')}" stroke-width="18"/>` + line(`M${at(5, 1060)} 1544v130M${at(5, 1060)} 1610h42M${at(5, 1060)} 1664h42`, 'kum', 18);
    a += box(at(5, 1010), 1990, 190, 190, 'kum', 40, 14) + dot(at(5, 1072), 2085, 17) + dot(at(5, 1138), 2085, 17);
    a += line(`M${at(5, 1100)} 2420C${at(5, 1100)} 2560 ${at(5, 960)} 2500 ${at(5, 960)} 2640S${at(5, 1160)} 2760 ${at(5, 1400)} 2700`, 'kum', 20) + box(at(5, 1046), 2320, 108, 104, 'kum', 24, 14) + line(`M${at(5, 1076)} 2316v-46M${at(5, 1124)} 2316v-46`, 'kum', 18);
    a += caption(5, 'Yazdıkların|evde kalır', 'Uygulama internete bağlanmaz', { c: 'white', top: 262 });

    // the walls between the rooms, and the ground
    for (let i = 0; i < 6; i += 1) a += rect(at(i, W) - 26, i ? -60 : 1010, GAP + 52, H + 120, 'derin');
    a += rect(-60, FLOOR - 10, END + 120, 20, 'derin');
    return strip(6, a);
}
