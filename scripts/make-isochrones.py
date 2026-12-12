#!/usr/bin/env python3
"""Draw the contour rings that frame the headshot.

Writes images/site/isochrones-light.svg and images/site/isochrones-dark.svg. The rings read as contour
lines, or as travel-time isochrones around a point: the portrait sits where a summit or a clinic would.
Colours come from the ColorBrewer YlGnBu scheme (Cynthia Brewer), a sequential ramp made for thematic
maps. The innermost ring is drawn heavier, like the index contour on a topographic map.

The output is deterministic. Run it again after any change, from the repository root:

    python scripts/make-isochrones.py

The stylesheet (_includes/custom/site-style.html) scales the drawing to the avatar box and sizes the
photo to 76% of it, so PHOTO_R must stay at 76 for the rings to clear the photo.
"""
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "images" / "site"

SIZE = 200          # viewBox units
PHOTO_R = 76        # radius of the photo inside the 200-unit box
POINTS = 48         # samples per ring

# base radius, wobble amplitude, stroke width (viewBox units). Rings never touch:
# each ring's widest point stays inside the next ring's narrowest point.
RINGS = [
    (79.5, 0.7, 1.8),   # index contour, next to the photo
    (84.0, 1.1, 1.1),
    (88.5, 1.5, 1.1),
    (93.0, 1.8, 1.1),
    (97.2, 2.0, 1.0),
]

PALETTES = {
    "light": ["#225ea8", "#1d91c0", "#41b6c4", "#7fcdbb", "#c7e9b4"],
    "dark": ["#7fcdbb", "#41b6c4", "#1d91c0", "#225ea8", "#253494"],
}


def ring_points(base, amp, k):
    points = []
    for i in range(POINTS):
        t = 2 * math.pi * i / POINTS
        wobble = (0.55 * math.sin(2 * t + 0.9 + 0.15 * k)
                  + 0.30 * math.sin(3 * t + 2.1 - 0.10 * k)
                  + 0.15 * math.sin(5 * t + 0.4 + 0.20 * k))
        r = base + amp * wobble
        points.append((SIZE / 2 + r * math.cos(t), SIZE / 2 + r * math.sin(t)))
    return points


def closed_path(points):
    """A closed Catmull-Rom spline through the points, written as cubic Bezier segments."""
    n = len(points)
    parts = [f"M{points[0][0]:.2f} {points[0][1]:.2f}"]
    for i in range(n):
        p0, p1, p2, p3 = points[i - 1], points[i], points[(i + 1) % n], points[(i + 2) % n]
        c1 = (p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6)
        c2 = (p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6)
        parts.append(f"C{c1[0]:.2f} {c1[1]:.2f} {c2[0]:.2f} {c2[1]:.2f} {p2[0]:.2f} {p2[1]:.2f}")
    return "".join(parts) + "Z"


def check_rings():
    previous_outer = PHOTO_R
    for base, amp, _ in RINGS:
        inner, outer = base - amp, base + amp
        if inner <= previous_outer:
            raise SystemExit(f"ring at {base} could touch the one inside it")
        previous_outer = outer
    if previous_outer > SIZE / 2:
        raise SystemExit("the outer ring leaves the drawing")


def main():
    check_rings()
    OUT.mkdir(parents=True, exist_ok=True)
    for name, colours in PALETTES.items():
        paths = []
        for k, ((base, amp, width), colour) in enumerate(zip(RINGS, colours)):
            d = closed_path(ring_points(base, amp, k))
            paths.append(f'<path d="{d}" stroke="{colour}" stroke-width="{width}"/>')
        svg = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {SIZE} {SIZE}" '
               f'fill="none" stroke-linejoin="round">' + "".join(paths) + "</svg>\n")
        target = OUT / f"isochrones-{name}.svg"
        target.write_text(svg, encoding="utf-8", newline="\n")
        print(f"wrote {target.relative_to(ROOT)} ({len(svg.encode('utf-8'))} bytes)")


if __name__ == "__main__":
    main()
