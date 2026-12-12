#!/usr/bin/env python3
"""Draw the default share image, images/og-image.png (1200 x 630).

It is the card people see when a page of the site is shared on LinkedIn, X, or in a chat. The name, title, field,
university, research themes and headshot come from _data/identity.yml and the address from _config.yml, so the card
never drifts from the site. The colours match _includes/custom/site-style.html.

Run from anywhere; needs Pillow and PyYAML:

    python scripts/make-og-image.py

Fonts: Segoe UI on Windows, DejaVu Sans on Linux. Set FONT_DIR to a folder holding the same file names to override.
"""
import os
from pathlib import Path

import yaml
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "images" / "og-image.png"

WIDTH, HEIGHT = 1200, 630
PAPER = "#ffffff"
INK = "#1c2533"
INK_SOFT = "#4b5767"
SEA = "#225ea8"
RULE = "#dbe2e8"

LEFT = 80                       # left edge of the text
PHOTO_CENTRE = (950, 300)
PHOTO_RADIUS = 178              # the photo itself
RING_RADIUS = 190               # one thin ring, with a small gap, like the site's headshot
LIMIT_BYTES = 300 * 1024        # rule A6

FONT_SETS = [
    (os.environ.get("FONT_DIR", ""), "segoeui.ttf", "segoeuib.ttf"),
    (os.environ.get("FONT_DIR", ""), "DejaVuSans.ttf", "DejaVuSans-Bold.ttf"),
    ("C:/Windows/Fonts", "segoeui.ttf", "segoeuib.ttf"),
    ("/usr/share/fonts/truetype/dejavu", "DejaVuSans.ttf", "DejaVuSans-Bold.ttf"),
]


def font_files():
    for folder, regular, bold in FONT_SETS:
        if folder and (Path(folder) / regular).is_file() and (Path(folder) / bold).is_file():
            return Path(folder) / regular, Path(folder) / bold
    raise SystemExit("No fonts found. Set FONT_DIR to a folder with segoeui.ttf and segoeuib.ttf (or DejaVu Sans).")


def circle_photo(path, radius):
    side = radius * 2
    photo = Image.open(path).convert("RGB")
    edge = min(photo.size)
    left, top = (photo.width - edge) // 2, (photo.height - edge) // 2
    photo = photo.crop((left, top, left + edge, top + edge)).resize((side, side), Image.Resampling.LANCZOS)
    scale = 4
    mask = Image.new("L", (side * scale, side * scale), 0)
    ImageDraw.Draw(mask).ellipse((0, 0, side * scale, side * scale), fill=255)
    return photo, mask.resize((side, side), Image.Resampling.LANCZOS)


def draw_ring(card, centre, radius, width, colour):
    scale = 4
    box = radius + width
    layer = Image.new("RGBA", (box * 2 * scale, box * 2 * scale), (0, 0, 0, 0))
    ImageDraw.Draw(layer).ellipse(
        (width * scale, width * scale, (box * 2 - width) * scale, (box * 2 - width) * scale),
        outline=colour, width=width * scale)
    layer = layer.resize((box * 2, box * 2), Image.Resampling.LANCZOS)
    card.paste(layer, (centre[0] - box, centre[1] - box), layer)


def main():
    identity = yaml.safe_load((ROOT / "_data" / "identity.yml").read_text(encoding="utf-8"))
    config = yaml.safe_load((ROOT / "_config.yml").read_text(encoding="utf-8"))
    address = config["url"].split("://", 1)[1].rstrip("/")

    regular, bold = font_files()
    def face(size, strong=False):
        return ImageFont.truetype(str(bold if strong else regular), size)

    card = Image.new("RGB", (WIDTH, HEIGHT), PAPER)
    draw = ImageDraw.Draw(card)

    draw.text((LEFT - 3, 96), identity["name"], font=face(78, True), fill=INK)
    draw.text((LEFT, 204), f"{identity['title']} in {identity['field']}", font=face(36), fill=INK_SOFT)
    draw.text((LEFT, 254), identity["organization"], font=face(32), fill=INK_SOFT)

    y = 336
    for theme in identity.get("themes", []):
        draw.ellipse((LEFT, y + 14, LEFT + 11, y + 25), fill=SEA)
        draw.text((LEFT + 28, y), theme, font=face(29), fill=INK)
        y += 46

    draw.line((LEFT, 520, 700, 520), fill=RULE, width=2)
    draw.text((LEFT, 540), address, font=face(31, True), fill=SEA)

    photo, mask = circle_photo(ROOT / identity["headshot"], PHOTO_RADIUS)
    draw_ring(card, PHOTO_CENTRE, RING_RADIUS, 4, SEA)
    card.paste(photo, (PHOTO_CENTRE[0] - PHOTO_RADIUS, PHOTO_CENTRE[1] - PHOTO_RADIUS), mask)

    card.save(OUT, "PNG", optimize=True)
    if OUT.stat().st_size > LIMIT_BYTES:
        card.quantize(colors=256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG).save(
            OUT, "PNG", optimize=True)
    print(f"wrote {OUT.relative_to(ROOT).as_posix()} ({OUT.stat().st_size // 1024} KB, {card.width} x {card.height})")


if __name__ == "__main__":
    main()
