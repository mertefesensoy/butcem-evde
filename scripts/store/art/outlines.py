#!/usr/bin/env python3
"""outlines.py: takes the caption letters out of Gabarito, once, with their kerning.

    python scripts/store/art/outlines.py <Gabarito[wght].ttf> > scripts/store/art/letters.json

Contract
    in : the font scripts/brand/gabarito.json names; its checksum must match. Needs fontTools and uharfbuzz.
         The font itself isn't kept here (SIL Open Font License 1.1).
    out: JSON, for each weight: every letter's outline as an SVG path (1000 units per em, y down, baseline 0),
         its width, and the kerning of every pair that has any. Drawing a caption then needs no font.
"""
import hashlib
import io
import json
import os
import sys

import uharfbuzz as hb
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

LETTERS = "ABCÇDEFGĞHIİJKLMNOÖPRSŞTUÜVYZabcçdefgğhıijklmnoöprsştuüvyz0123456789 .,:;?!%+-/'’&₺"
HERE = os.path.dirname(os.path.abspath(__file__))
source = sys.argv[1]
known = json.load(open(os.path.join(HERE, "..", "..", "brand", "gabarito.json"), encoding="utf-8"))
digest = hashlib.sha256(open(source, "rb").read()).hexdigest()
if digest != known["sha256"]:
    raise SystemExit(f"another font than the wordmark's: {digest}")

out = {k: known[k] for k in ("version", "copyright", "licence", "source", "sha256")}
out["weights"] = {}
for weight in (500, 600):
    font = instancer.instantiateVariableFont(TTFont(source), {"wght": weight})
    data = io.BytesIO()
    font.save(data)
    shaper = hb.Font(hb.Face(data.getvalue()))
    upem, cmap, glyphs = font["head"].unitsPerEm, font.getBestCmap(), font.getGlyphSet()
    missing = [c for c in LETTERS if ord(c) not in cmap]
    scale = 1000 / upem

    def advance(text):
        buffer = hb.Buffer()
        buffer.add_str(text)
        buffer.guess_segment_properties()
        buffer.language = "tr"
        hb.shape(shaper, buffer, {"liga": False, "clig": False})
        return sum(p.x_advance for p in buffer.glyph_positions) * scale

    letters = {}
    for c in LETTERS:
        if c in missing:
            continue
        pen = SVGPathPen(glyphs, ntos=lambda v: "%g" % round(v, 1))
        glyphs[cmap[ord(c)]].draw(TransformPen(pen, (scale, 0, 0, -scale, 0, 0)))
        letters[c] = [round(advance(c), 2), pen.getCommands()]
    pairs = {}
    for a in letters:
        for b in letters:
            k = round(advance(a + b) - letters[a][0] - letters[b][0], 1)
            if abs(k) >= 0.5:
                pairs[a + b] = k
    out["weights"][str(weight)] = {"letters": letters, "pairs": pairs}
    print(f"wght {weight}: {len(letters)} letters, {len(pairs)} pairs, missing {missing!a}", file=sys.stderr)
sys.stdout.reconfigure(encoding="utf-8", newline="\n")
print(json.dumps(out, ensure_ascii=False, indent=0))
