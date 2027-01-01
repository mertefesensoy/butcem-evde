"""font.py: the headings' font for the web pages, as small as it gets.

    python scripts/store/pages/font.py <Gabarito[wght].ttf>

in : the variable font whose checksum is in scripts/brand/gabarito.json (needs fonttools and brotli).
out: scripts/store/pages/gabarito.woff2, weight 600, only the letters that Turkish headings need.
     Same font, same bytes: the time stamp inside is set to 0.
The font's licence (SIL OFL 1.1) asks that it travels with it: scripts/store/pages/OFL.txt.
"""
import hashlib, io, json, pathlib, sys
from fontTools.subset import Options, Subsetter
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

here = pathlib.Path(__file__).parent
data = pathlib.Path(sys.argv[1]).read_bytes()
wanted = json.loads((here.parents[1] / "brand" / "gabarito.json").read_text(encoding="utf-8"))["sha256"]
assert hashlib.sha256(data).hexdigest() == wanted, "this is another version of the font"
font = instantiateVariableFont(TTFont(io.BytesIO(data), recalcTimestamp=False), {"wght": 600})
options = Options(layout_features=["kern", "liga"], name_IDs=[0, 1, 2, 13, 14], notdef_outline=True)
subset = Subsetter(options)
subset.populate(text="ABCÇDEFGĞHIİJKLMNOÖPQRSŞTUÜVWXYZabcçdefgğhıijklmnoöpqrsştuüvwxyzâîû0123456789 .,:;?!'\"“”’()-–·/%")
subset.subset(font)
font["head"].modified = font["head"].created = 0
font.flavor = "woff2"
font.save(here / "gabarito.woff2")
print((here / "gabarito.woff2").stat().st_size, "bytes")
