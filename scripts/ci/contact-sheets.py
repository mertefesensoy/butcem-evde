#!/usr/bin/env python3
"""contact-sheets.py <pictures dir> <out dir>
contact-sheets.py --pages <attachments dir> <out dir>

One sheet per screen, so a person sees a screen in every look at a glance, and _overview.png with every
screen once in light and dark. Reads <screen>-<small|large|se>-<light|dark>-<tr|en>[-xxl].png below the first
folder (screens.sh makes them). moment-<milliseconds> are frames of one strip, moment.png. One from the folder failed is marked: it shows what went wrong.

With --pages: one sheet per screen from top to bottom, first at the normal text size, then at the largest.
Reads what `xcresulttool export attachments` wrote for UITests/AccessibilityTests.swift.

Needs Pillow. Exit 1 if there are no pictures or a name can't be read.
"""
import json
import re
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

WIDTH, GAP, CAPTION = 390, 16, 34  # one picture is as wide as the small iPhone in points
LOOKS = [("light", ""), ("dark", ""), ("light", "-xxl"), ("dark", "-xxl")]
NAME = re.compile(r"^(.+)-(small|large|se)-(light|dark)-(tr|en)(-xxl)?\.png$")
PAGE = re.compile(r"^(.+?)(-xxl)?-page(\d+)_")
FONT = ImageFont.load_default(size=20)


def sheet(rows, file):
    """rows: lists of (caption, path); a row keeps its own height."""
    tiles = [[(caption, shrink(path)) for caption, path in row] for row in rows if row]
    width = max(len(row) for row in tiles) * (WIDTH + GAP) + GAP
    height = sum(max(t.height for _, t in row) + CAPTION + GAP for row in tiles) + GAP
    page = Image.new("RGB", (width, height), "#8a8a8a")
    draw, y = ImageDraw.Draw(page), GAP
    for row in tiles:
        for column, (caption, tile) in enumerate(row):
            x = GAP + column * (WIDTH + GAP)
            draw.text((x, y), caption, fill="white", font=FONT)
            page.paste(tile, (x, y + CAPTION))
        y += max(t.height for _, t in row) + CAPTION + GAP
    page.save(file)
    print(f"{file}: {sum(map(len, rows))} pictures, {width} x {height}")


def shrink(path):
    picture = Image.open(path).convert("RGB")
    return picture.resize((WIDTH, round(picture.height * WIDTH / picture.width)), Image.LANCZOS)


def mark(path):
    return " FAILED" if path.parent.name == "failed" else ""


def main(source, out):
    pictures, strip = {}, []
    for path in sorted(Path(source).rglob("*.png")):
        found = NAME.match(path.name)
        if not found:
            sys.exit(f"{path}: not a name this script knows")
        screen, device, look, language, size = found.groups()
        if screen.startswith("moment-"):
            strip.append((f"{int(screen[7:])} ms{mark(path)}", path))
            continue
        pictures.setdefault(screen, {})[device, look, size or "", language] = path
    if not pictures and not strip:
        sys.exit(f"no pictures under {source}")
    Path(out).mkdir(parents=True, exist_ok=True)
    if strip:
        sheet([strip], Path(out) / "moment.png")
    for screen, of in pictures.items():
        rows = [
            [(f"{device} {look}{size} {language}{mark(of[device, look, size, language])}", of[device, look, size, language])
             for look, size in LOOKS for language in ("tr",) if (device, look, size, language) in of]
            for device in ("small", "large", "se")
        ]
        sheet(rows, Path(out) / f"{screen}.png")
    # The overview takes the first device and language there is, eight screens to a row.
    overview = []
    for look in ("light", "dark"):
        row = []
        for screen, of in pictures.items():
            path = next((p for (_, l, size, _), p in of.items() if l == look and not size), None)
            if path:
                row.append((screen + mark(path), path))
        overview += [row[i:i + 8] for i in range(0, len(row), 8)]
    if any(overview):
        sheet(overview, Path(out) / "_overview.png")


def pages(source, out):
    screens = {}
    # One folder per result bundle. A screen that hung is in two of them, and the later one counts.
    for manifest in sorted(Path(source).rglob("manifest.json")):
        for test in json.loads(manifest.read_text(encoding="utf8")):
            for attachment in test["attachments"]:
                found = PAGE.match(attachment["suggestedHumanReadableName"])
                if found:
                    screen, size, page = found.groups()
                    rows = screens.setdefault(screen, {"": {}, "-xxl": {}})
                    rows[size or ""][int(page)] = manifest.parent / attachment["exportedFileName"]
    if not screens:
        sys.exit(f"no pages in {source}")
    Path(out).mkdir(parents=True, exist_ok=True)
    for screen, rows in screens.items():
        sheet([[(f"{'largest text' if size else 'normal text'}, page {n}", path) for n, path in sorted(of.items())]
               for size, of in rows.items()], Path(out) / f"{screen}-pages.png")


if __name__ == "__main__":
    if sys.argv[1] == "--pages":
        pages(*sys.argv[2:4])
    else:
        main(*sys.argv[1:3])
