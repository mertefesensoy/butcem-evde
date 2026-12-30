#!/usr/bin/env python3
"""outlines.py: takes the wordmark's letters out of the font, once.

    python scripts/brand/outlines.py <Gabarito[wght].ttf> > scripts/brand/gabarito.json

Contract
    in : Gabarito from https://github.com/google/fonts (ofl/gabarito). Needs fontTools. The font itself
         isn't kept here.
    out: JSON with where the letters come from and each letter's outline as an SVG path, 1000 units per
         em, y down, baseline at 0. build.mjs places the letters and adds the round drops.
"""
import hashlib
import json
import sys

from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

LETTERS = "butcemvd"

source = sys.argv[1]
font = TTFont(source)
name = font["name"]
semibold = instancer.instantiateVariableFont(font, {"wght": 600})
glyphs, characters, widths = semibold.getGlyphSet(), semibold.getBestCmap(), semibold["hmtx"]


def write(*numbers):
    return " ".join("%g" % (round(n, 1) + 0) for n in numbers)


def outline(letter):
    pen = DecomposingRecordingPen(glyphs)
    glyphs[characters[ord(letter)]].draw(pen)
    path = ""
    for operation, points in pen.value:
        flat = [(x, -y) for x, y in points]
        if operation == "closePath":
            path += "Z"
        elif operation in ("moveTo", "lineTo"):
            path += ("M" if operation == "moveTo" else "L") + write(*flat[0])
        elif operation == "qCurveTo":
            # Between two control points of a TrueType curve there is a point on the curve, halfway.
            for i, (x, y) in enumerate(flat[:-1]):
                last = i == len(flat) - 2
                end = flat[-1] if last else ((x + flat[i + 1][0]) / 2, (y + flat[i + 1][1]) / 2)
                path += "Q" + write(x, y, *end)
        else:
            raise SystemExit(f"{letter}: no {operation} expected")
    return {"width": widths[characters[ord(letter)]][0], "path": path}


print(json.dumps({
    "font": "Gabarito SemiBold (wght 600)",
    "version": name.getDebugName(5),
    "copyright": name.getDebugName(0),
    "licence": "SIL Open Font License 1.1, https://openfontlicense.org",
    "source": "https://github.com/google/fonts/blob/6e618b080197e762c82eb52ec39e96b3cf677417/ofl/gabarito/Gabarito%5Bwght%5D.ttf",
    "sha256": hashlib.sha256(open(source, "rb").read()).hexdigest(),
    "space": widths[characters[ord(" ")]][0],
    "letters": {letter: outline(letter) for letter in LETTERS},
}, indent=2, ensure_ascii=False))
