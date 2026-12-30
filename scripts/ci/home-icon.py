#!/usr/bin/env python3
"""home-icon.py <home screen.bmp> [<the same without the app>.bmp]

Says whether our icon is the first one on the Home Screen, with its own name under it. Reads BMP files, as sips
writes them, because a runner has no image library. Prints why not, and exits with 1.

The place of the first icon is measured in shares of the display: it holds for iPhones with and without a home
button. There each of the icon's three colours covers 6 to 11 percent of the pixels, and next to nothing on the
rest of the page (run 52695975182). The name can't be read here, so it only has to differ from the name that
stands there without the app.
"""
import struct
import sys

COLOURS = {"frame #0B4F5C": (0x0B, 0x4F, 0x5C), "sky #7FD6D0": (0x7F, 0xD6, 0xD0), "water #0B6E75": (0x0B, 0x6E, 0x75)}
NEAR = 18  # iOS lays a little glass over the icon
SHARE = 0.03


def read(path):
    data = open(path, "rb").read()
    start, = struct.unpack_from("<I", data, 10)
    width, height = struct.unpack_from("<ii", data, 18)
    size = struct.unpack_from("<H", data, 28)[0] // 8
    row = (width * size + 3) // 4 * 4
    rows = [data[start + row * y:start + row * y + width * size] for y in range(abs(height))]
    if height > 0:
        rows.reverse()  # from the bottom up
    return rows, width, abs(height), size


def main():
    rows, width, height, size = read(sys.argv[1])
    top, bottom, right = height * 5 // 100, height * 20 // 100, width * 27 // 100
    counts, total = dict.fromkeys(COLOURS, 0), 0
    for row in rows[top:bottom]:
        for x in range(0, right * size, size):
            blue, green, red = row[x], row[x + 1], row[x + 2]
            total += 1
            for name, colour in COLOURS.items():
                if abs(red - colour[0]) <= NEAR and abs(green - colour[1]) <= NEAR and abs(blue - colour[2]) <= NEAR:
                    counts[name] += 1
    missing = [f"{name} {counts[name] / total:.1%}" for name in COLOURS if counts[name] < SHARE * total]
    if missing:
        return "our icon isn't the first one: too little " + ", ".join(missing)
    if len(sys.argv) > 2:
        # The name stands under the last row in which the frame's colour is more than a stray pixel.
        frame = COLOURS["frame #0B4F5C"]
        lowest = max(y for y in range(top, bottom) if right < 10 * sum(
            all(abs(rows[y][x + 2 - i] - frame[i]) <= NEAR for i in range(3)) for x in range(0, right * size, size)))
        others, other_width, other_height, other_size = read(sys.argv[2])
        if (other_width, other_height, other_size) != (width, height, size):
            return "the two pictures have different sizes"
        name = range(lowest + 1, min(lowest + 1 + height * 3 // 100, height))
        if all(rows[y][:right * size] == others[y][:right * size] for y in name):
            return "the name under the first icon is the same with and without the app"
    return None


why = main()
if why:
    print(why)
    sys.exit(1)
