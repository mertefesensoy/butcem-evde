#!/usr/bin/env python3
"""tab-labels.py <pictures dir>

Measures in every picture with a tab bar whether the name of the selected tab can be read. The bar is iOS's glass:
its colour comes from what lies behind it, and iOS 26 and 27 mix it differently. So no pair of colours in the code
can prove this, and an interface test proves it only for the version it runs on.

The label's box is a strip of the bar at a known place. The commonest colour in it is the ground, and the text is the
colour that differs most from it, if it isn't a stray pixel. WCAG asks for 4.5 to 1 at this size.

Reads what screens.sh saves: <screen>-<small|large|se>-<light|dark>-tr[-xxl].png. Needs Pillow. Exit 1 if a label has
less than 4.5 to 1, or if a picture that should have a tab bar can't be found at all.
"""
import re
import sys
from collections import Counter
from pathlib import Path

from PIL import Image

# Which tab is selected on which screen, from the left.
TABS = {"ozet": 0, "bos-ozet": 0, "eldeki-para-sor": 0, "eldeki-para-eksi": 0, "yatirim-kaydi": 0,
        "aylar": 1, "aylar-ara": 1, "ay": 1, "bos-aylar": 1, "yatirim": 2, "bos-yatirim": 2,
        "hedef": 3, "ayrintilar": 3, "bos-hedef": 3, "borc": 4, "bos-borc": 4}
NAME = re.compile(r"^(.+)-(small|large|se)-(light|dark)-tr(-xxl)?\.png$")
# Points: the width of the display and the distance of two tabs. The label's middle is UP points above the lower edge.
# Measured in the pictures of iOS 26.5 (runs 52962035795 and 52972641093).
PHONES = {"small": (390, 66.2), "large": (440, 76.5), "se": (375, 62.5)}
UP = 37.7
LEAST = 4.5


def luminance(colour):
    parts = [v / 255 for v in colour]
    parts = [v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4 for v in parts]
    return 0.2126 * parts[0] + 0.7152 * parts[1] + 0.0722 * parts[2]


def contrast(one, other):
    light, dark = sorted((luminance(one), luminance(other)), reverse=True)
    return (light + 0.05) / (dark + 0.05)


def measure(path, tab, phone):
    width, step = PHONES[phone]
    picture = Image.open(path).convert("RGB")
    scale = picture.width / width
    x, y = width / 2 + (tab - 2) * step, picture.height / scale - UP
    box = picture.crop(tuple(round(v * scale) for v in (x - 18, y - 5, x + 18, y + 5)))
    # Steps of 6, so that the grain of the glass counts as one colour.
    colours = Counter(tuple(v // 6 * 6 for v in box.getpixel((i, j))) for i in range(box.width) for j in range(box.height))
    ground = colours.most_common(1)[0][0]
    enough = box.width * box.height * 0.01
    text = max((c for c, count in colours.items() if count >= enough), key=lambda c: contrast(c, ground))
    return contrast(text, ground), text, ground


def main(folder):
    seen, bad = set(), 0
    for path in sorted(Path(folder).rglob("*.png")):
        name = NAME.match(path.name)
        if not name or path.parent.name == "failed":
            continue
        screen = "hedef" if name[1].startswith("moment-") else name[1]
        if screen not in TABS:
            continue
        ratio, text, ground = measure(path, TABS[screen], name[2])
        seen.add(screen)
        if ratio < LEAST:
            bad += 1
            print(f"::error::{path.name}: the selected tab's name has {ratio:.2f} to 1, {text} on {ground}")
        else:
            print(f"{path.name}: {ratio:.1f}")
    missing = sorted(set(TABS) - seen)
    if missing:
        print(f"::error::no picture of {', '.join(missing)}")
    print(f"{len(seen)} screens with a tab bar, {bad} pictures below {LEAST} to 1")
    return 1 if bad or missing else 0


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    sys.exit(main(sys.argv[1]))
