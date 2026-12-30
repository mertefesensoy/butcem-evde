/**
 * raster.mjs: draws the brand's flat shapes to pixels and reads and writes PNG, with nothing but Node.
 *
 * Contract
 *   draw(shapes, view, width, height) -> Uint8Array, RGBA, transparent where nothing is painted
 *     shapes: [{ path, fill: '#RRGGBB' }], painted in order. A path is a list of ['M',x,y], ['L',x,y],
 *     ['C',x1,y1,x2,y2,x,y] and ['Z']. Fills use the nonzero rule, like SVG and SwiftUI.
 *     { clip: path, shapes } is a group: it is painted on its own first and then cut out as one picture,
 *     so that no colour under another one shows along the cut.
 *     Anti-aliasing: 16 scan lines per pixel row, with exact horizontal coverage on each.
 *   stroke(path, width) -> path      the area of a line with round ends and joins
 *   readPNG(bytes) -> { width, height, pixels }          8-bit RGB or RGBA, not interlaced; always gives RGBA
 *   writePNG({ width, height, pixels }) -> Buffer        8-bit sRGB; no alpha channel if every pixel is opaque
 */
import zlib from 'node:zlib';

const LINES = 16;

/** Turns a path into closed polygons. Curves become 64 straight pieces: under 0.01 px of error at 1024 px. */
export function flatten(path) {
    const polygons = [];
    let at = [0, 0];
    let polygon = [];
    const close = () => { if (polygon.length > 2) polygons.push(polygon); polygon = []; };
    for (const [command, ...v] of path) {
        if (command === 'M') { close(); at = v; polygon = [at]; }
        else if (command === 'L') { at = v; polygon.push(at); }
        else if (command === 'C') {
            const [x1, y1, x2, y2, x, y] = v;
            const [x0, y0] = at;
            for (let i = 1; i <= 64; i++) {
                const t = i / 64, s = 1 - t;
                polygon.push([
                    s ** 3 * x0 + 3 * s * s * t * x1 + 3 * s * t * t * x2 + t ** 3 * x,
                    s ** 3 * y0 + 3 * s * s * t * y1 + 3 * s * t * t * y2 + t ** 3 * y,
                ]);
            }
            at = [x, y];
        } else if (command === 'Z') close();
        else throw new Error(`flatten: no command ${command}`);
    }
    close();
    return polygons;
}

/** One capsule for each straight piece. They all run the same way round, so where they overlap they stay one area. */
export function stroke(path, width) {
    const r = width / 2, half = 24;
    const pieces = [];
    let start, at;
    for (const [command, ...v] of path) {
        if (command === 'M') { start = v; at = v; continue; }
        const line = command === 'Z' ? [at, start] : command === 'L' ? [at, v] : flatten([['M', ...at], [command, ...v]])[0];
        for (let i = 1; i < line.length; i++) pieces.push([line[i - 1], line[i]]);
        at = line.at(-1);
    }
    return pieces.filter(([a, b]) => a[0] !== b[0] || a[1] !== b[1]).flatMap(([a, b]) => {
        const angle = Math.atan2(b[1] - a[1], b[0] - a[0]);
        const end = ([x, y], from) => Array.from({ length: half + 1 }, (_, i) => from + (i / half) * Math.PI)
            .map((t) => [x + r * Math.cos(t), y + r * Math.sin(t)]);
        return [...end(b, angle - Math.PI / 2), ...end(a, angle + Math.PI / 2)].map((p, i) => [i ? 'L' : 'M', ...p]).concat([['Z']]);
    });
}

/** Calls paint(index of the pixel, share of it that is covered) for every pixel the path touches. */
function cover(path, view, width, height, paint) {
    const sx = width / view.width, sy = height / view.height;
    const covered = new Float64Array(width);
    const edges = [];
    for (const polygon of flatten(path)) {
        polygon.forEach(([ax, ay], i) => {
            const [bx, by] = polygon[(i + 1) % polygon.length];
            const a = [(ax - view.x) * sx, (ay - view.y) * sy], b = [(bx - view.x) * sx, (by - view.y) * sy];
            if (a[1] !== b[1]) edges.push(a[1] < b[1] ? [...a, ...b, 1] : [...b, ...a, -1]);
        });
    }
    for (let row = 0; row < height; row++) {
        const near = edges.filter((e) => e[1] < row + 1 && e[3] > row);
        if (!near.length) continue;
        covered.fill(0);
        for (let line = 0; line < LINES; line++) {
            const y = row + (line + 0.5) / LINES;
            const hits = near.filter((e) => e[1] <= y && e[3] > y)
                .map((e) => [e[0] + ((y - e[1]) / (e[3] - e[1])) * (e[2] - e[0]), e[4]])
                .sort((p, q) => p[0] - q[0]);
            let winding = 0;
            for (let i = 0; i + 1 < hits.length; i++) {
                winding += hits[i][1];
                if (!winding) continue;
                const from = Math.max(0, hits[i][0]), to = Math.min(width, hits[i + 1][0]);
                for (let x = Math.floor(from); x < to; x++) covered[x] += Math.min(to, x + 1) - Math.max(from, x);
            }
        }
        for (let x = 0; x < width; x++) if (covered[x]) paint(row * width + x, Math.min(1, covered[x] / LINES));
    }
}

export function draw(shapes, view, width, height) {
    const pixels = new Uint8Array(width * height * 4);
    const over = (at, ink, a) => {
        if (!a) return;
        const p = at * 4, under = (pixels[p + 3] / 255) * (1 - a), alpha = a + under;
        for (let c = 0; c < 3; c++) pixels[p + c] = Math.round((pixels[p + c] * under + ink[c] * a) / alpha);
        pixels[p + 3] = Math.round(alpha * 255);
    };
    for (const { path, fill, clip, shapes: group } of shapes) {
        if (group) {
            const own = draw(group, view, width, height);
            cover(clip, view, width, height, (i, a) => over(i, own.subarray(i * 4, i * 4 + 3), (a * own[i * 4 + 3]) / 255));
        } else {
            const ink = [1, 3, 5].map((i) => parseInt(fill.slice(i, i + 2), 16));
            cover(path, view, width, height, (i, a) => over(i, ink, a));
        }
    }
    return pixels;
}

export function readPNG(bytes) {
    if (bytes.readUInt32BE(0) !== 0x89504e47) throw new Error('not a PNG');
    let header;
    const data = [];
    for (let p = 8; p < bytes.length;) {
        const length = bytes.readUInt32BE(p), type = bytes.toString('latin1', p + 4, p + 8);
        const body = bytes.subarray(p + 8, p + 8 + length);
        if (type === 'IHDR') header = { width: body.readUInt32BE(0), height: body.readUInt32BE(4), depth: body[8], color: body[9], interlace: body[12] };
        if (type === 'IDAT') data.push(body);
        p += length + 12;
    }
    const { width, height, depth, color, interlace } = header;
    if (depth !== 8 || interlace || (color !== 2 && color !== 6)) throw new Error(`PNG of depth ${depth}, colour type ${color}: only 8-bit RGB and RGBA are read`);
    const channels = color === 6 ? 4 : 3, stride = width * channels;
    const raw = zlib.inflateSync(Buffer.concat(data));
    const pixels = new Uint8Array(stride * height);
    for (let y = 0; y < height; y++) {
        const filter = raw[y * (stride + 1)];
        for (let i = 0; i < stride; i++) {
            const left = i >= channels ? pixels[y * stride + i - channels] : 0;
            const up = y ? pixels[(y - 1) * stride + i] : 0;
            const corner = y && i >= channels ? pixels[(y - 1) * stride + i - channels] : 0;
            let guess = 0;
            if (filter === 1) guess = left;
            else if (filter === 2) guess = up;
            else if (filter === 3) guess = (left + up) >> 1;
            else if (filter === 4) {
                const e = left + up - corner, a = Math.abs(e - left), b = Math.abs(e - up), c = Math.abs(e - corner);
                guess = a <= b && a <= c ? left : b <= c ? up : corner;
            }
            pixels[y * stride + i] = raw[y * (stride + 1) + 1 + i] + guess;
        }
    }
    if (channels === 4) return { width, height, pixels };
    const rgba = new Uint8Array(width * height * 4).fill(255);
    for (let i = 0; i < width * height; i++) rgba.set(pixels.subarray(i * 3, i * 3 + 3), i * 4);
    return { width, height, pixels: rgba };
}

export function writePNG({ width, height, pixels }) {
    const chunk = (type, body) => {
        const named = Buffer.concat([Buffer.from(type, 'latin1'), body]);
        const length = Buffer.alloc(4), sum = Buffer.alloc(4);
        length.writeUInt32BE(body.length);
        sum.writeUInt32BE(zlib.crc32(named));
        return Buffer.concat([length, named, sum]);
    };
    const opaque = pixels.every((v, i) => i % 4 !== 3 || v === 255);
    const channels = opaque ? 3 : 4, stride = width * channels + 1;
    const header = Buffer.alloc(13);
    header.writeUInt32BE(width, 0);
    header.writeUInt32BE(height, 4);
    header.set([8, opaque ? 2 : 6, 0, 0, 0], 8);
    const raw = Buffer.alloc(stride * height);
    for (let i = 0; i < width * height; i++) {
        raw.set(pixels.subarray(i * 4, i * 4 + channels), Math.floor(i / width) * stride + 1 + (i % width) * channels);
    }
    return Buffer.concat([
        Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
        chunk('IHDR', header), chunk('sRGB', Buffer.from([0])), chunk('IDAT', zlib.deflateSync(raw, { level: 9 })), chunk('IEND', Buffer.alloc(0)),
    ]);
}
