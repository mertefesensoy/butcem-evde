/**
 * scenes.mjs: the drawings on the pages that have nothing to show yet, or can't show it.
 *
 * All of them are one place, the shore the app is named for: the house, the jetty, the washing line. Each lies in
 * a pebble of `sig` (the sky of every lake in the app), so one file does for light and dark. One solid bead per
 * scene, the same bead as in the symbols, always the thing that is missing or waiting.
 *
 * Water: a lake drawn here lies far away, as a flat ellipse. It never has a height, because in this app the height
 * of water is a number (DESIGN.md, "Water levels").
 *
 * Grid 240 x 160. Colours are the names of tokens; build.mjs puts in the values.
 */
const W = 240;
const line = (d, w = 3, c = 'derin') => `<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
const fill = (d, c) => `<path d="${d}" fill="${c}"/>`;
const drawn = (d, c = 'white', w = 3) => `<path d="${d}" fill="${c}" stroke="derin" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
const bead = (x, y, r = 6) => `<circle cx="${x}" cy="${y}" r="${r}" fill="derin"/>`;

/** A flat stone, not a circle: a circle with something in it is a bowl, and a bowl shows a percentage. */
const PEBBLE = 'M30 40C52 10 104 6 146 10C190 14 226 40 230 80C234 122 196 150 142 153C84 157 28 150 12 112C2 86 14 62 30 40Z';
/** The part of a cubic curve between t0 and t1 (de Casteljau), as its four points. */
function part(p, t0, t1) {
    const mix = (a, b, t) => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t];
    const cut = (q, t) => {
        const [a, b, c] = [mix(q[0], q[1], t), mix(q[1], q[2], t), mix(q[2], q[3], t)];
        const [d, e] = [mix(a, b, t), mix(b, c, t)];
        return [[q[0], a, d, mix(d, e, t)], [mix(d, e, t), e, c, q[3]]];
    };
    return cut(cut(p, t1)[0], t0 / t1)[1];
}
const at = ([x, y]) => `${x.toFixed(2)} ${y.toFixed(2)}`;
/** Land inside the pebble. Its outer edge is cut from the pebble's own curves, so nothing needs a clip and no sky shows under it. */
const RIGHT = part([[230, 80], [234, 122], [196, 150], [142, 153]], 0.1, 1);
const LEFT = part([[12, 112], [2, 86], [14, 62], [30, 40]], 0, 0.12);
const LAND = `M${at(LEFT[3])}C40 94 74 100 112 97C152 93 192 88 ${at(RIGHT[0])}C${at(RIGHT[1])} ${at(RIGHT[2])} 142 153C84 157 28 150 12 112C${at(LEFT[1])} ${at(LEFT[2])} ${at(LEFT[3])}Z`;
const HILLS = 'M22 99C40 78 58 74 76 86C92 66 116 60 138 80C156 70 184 70 204 91C150 92 90 101 22 99Z';
const shore = fill(PEBBLE, 'sig') + fill(HILLS, 'uzak') + fill(LAND, 'kum');
/** The lake, far away and lying flat. */
const far = (x, y, rx = 34) => `<ellipse cx="${x}" cy="${y}" rx="${rx}" ry="${(rx / 5.2).toFixed(1)}" fill="derin"/>` + line(`M${x - rx * 0.42} ${y}h${(rx * 0.5).toFixed(1)}`, 1.8, 'sig');
const house = (shut) => drawn('M76 74h62v50h-62Z') + drawn('M66 78L107 44L148 78Z', 'su') + drawn('M122 52v-14h10v23', 'white')
    + (shut
        ? drawn('M84 84h16v16h-16ZM114 84h16v16h-16Z', 'derin') + line('M92 85v14M122 85v14', 1.8, 'sig')
        : drawn('M84 84h16v16h-16Z', 'sig') + line('M92 84v16M84 92h16', 1.8))
    + (shut ? '' : drawn('M112 124v-32a9 9 0 0 1 18 0v32Z', 'su'));
const post = (x, y, h) => drawn(`M${x} ${y}h9v${h}h-9Z`, 'white');

export const SCENES = {
    ev: { for: 'the first start, and Özet without a record', art: shore + far(188, 108, 27) + house(false) + line('M121 124c2 12 22 8 34 14', 2.4) + bead(125.5, 109, 2.6) + bead(176, 128, 6) },
    aylar: {
        for: 'Aylar without a record: the pages are still blank',
        art: shore + far(120, 107, 30) + line('M38 40v86M202 36v88', 4) + line('M38 48C84 62 152 62 202 44', 2.4)
            + drawn('M56 55l28 5l-5 36l-28 -5Z') + drawn('M103 60h28v36h-28Z') + drawn('M150 58l27 -6l7 36l-27 6Z')
            + line('M55 65l27 4.8M103 70h28M152 68l27 -6', 2.4) + line('M69 54v7M117 57v7M164 51v7', 3) + bead(117, 83, 5.5),
    },
    yatirim: {
        for: 'Yatırım without an asset',
        art: shore + far(56, 108, 26) + drawn('M92 102h56l-7 32h-42Z', 'su') + drawn('M88 94h64v10h-64Z')
            + line('M120 92V58', 3) + drawn('M120 70C120 54 108 46 90 46C90 62 102 70 120 70Z') + drawn('M120 60C120 46 132 36 152 37C151 52 138 60 120 60Z') + bead(174, 126, 6),
    },
    borc: {
        for: 'Borç without a debt: nothing is tied to the jetty',
        art: shore + `<ellipse cx="150" cy="118" rx="66" ry="14" fill="derin"/>` + line('M176 124h22M112 124h10', 1.8, 'sig')
            + post(74, 100, 34) + post(122, 98, 30) + drawn('M34 92h118l8 11h-128Z') + line('M58 93l-3 9M82 93l-2 9M106 93v9M130 93l2 9', 2.2)
            + post(134, 66, 27) + line('M133 74c-6 0 -8 7 0 7h11c8 0 6 -7 0 -7M134 82c-14 2 -14 14 -24 9', 2.4) + bead(138.5, 58, 6),
    },
    hedef: {
        for: 'Hedef without a goal: the bowl is empty and the bead waits',
        art: shore + far(188, 108, 27) + drawn('M72 82h84c0 26 -16 44 -42 44s-42 -18 -42 -44Z') + line('M98 133h32', 4) + line('M84 92c1 9 5 16 11 21', 2.4, 'sig') + bead(114, 48, 8),
    },
    kilitli: { for: "the iPhone hasn't been unlocked since it started", art: shore + far(188, 108, 27) + house(true) + drawn('M98 124v-19h18v19Z', 'su') + bead(111, 115, 2.2) + bead(190, 38, 9) },
    'bozuk-dosya': {
        for: "a file that can't be read: the jetty has a gap",
        art: shore + `<ellipse cx="122" cy="120" rx="94" ry="16" fill="derin"/>` + line('M96 126h26M160 124h18', 1.8, 'sig')
            + post(46, 98, 34) + post(84, 98, 28) + post(150, 98, 28) + post(188, 98, 32)
            + drawn('M30 90h62l-5 11h-60Z') + drawn('M146 90h62l4 11h-62Z') + line('M52 91l-2 9M72 91l-1 9M166 91l1 9M188 91l2 9', 2.2)
            + drawn('M104 112l28 -7l3 9l-28 7Z') + bead(178, 80, 6),
    },
    'yeni-surum': {
        for: 'a file written by a newer version: a letter from later',
        art: shore + far(60, 108, 30) + `<g transform="rotate(-24 128 104)">` + drawn('M96 88h52c8 0 12 6 20 6h16v18h-16c-8 0 -12 6 -20 6h-52a9 9 0 0 1 -9 -9v-12a9 9 0 0 1 9 -9Z', 'sig')
            + drawn('M104 96h34v14h-34Z') + line('M110 101h20M110 105.5h12', 1.8) + '</g>' + bead(191, 74, 6),
    },
    'dolu-gol': {
        for: 'a goal that has been reached. Waits for Hedef (App/Goal)',
        art: shore + '<ellipse cx="121" cy="117" rx="96" ry="22" fill="derin"/>' + line('M60 124h26M150 128h30M108 108h16', 1.8, 'sig')
            + drawn('M70 113a17 6 0 1 0 30 -2l-14 3Z', 'su', 2.4) + drawn('M150 114a19 7 0 1 0 33 -3l-15 3Z', 'su', 2.4)
            + drawn('M164 108c-10 -2 -13 -9 -12 -15c5 1 8 3 10 6c0 -6 3 -10 6 -13c3 3 6 7 6 13c2 -3 5 -5 10 -6c1 6 -2 13 -12 15Z') + bead(168, 78, 5),
    },
};
export const SCENE_SIZE = [W, 160];
