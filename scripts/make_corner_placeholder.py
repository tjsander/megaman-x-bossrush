#!/usr/bin/env python3
"""Write the numbered placeholder corner art (default out/corners_placeholder.png; or give a path).
build.py uses it when art/corners.png doesn't exist. See "Corner art" in README.md.

art/corners.png: 144x48 indexed-colour PNG, the three 48x48 corners side by side:
  x 0-47 upper-left corner, x 48-95 upper-right corner, x 96-143 lower-left corner.
  Up to 15 colours per corner plus transparent; build.py makes each corner's palette from the colours it uses.
"""
import pathlib, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))
import indexed_png

# 3x5 digit glyphs, drawn scaled up
DIGITS = {
    1: ["010", "110", "010", "010", "111"],
    2: ["111", "001", "111", "100", "111"],
    3: ["111", "001", "011", "001", "111"],
}
ACCENTS = [(232, 72, 72), (72, 200, 104), (88, 136, 248)]


def main(dest=None):
    palette, px = [], [[0] * 144 for _ in range(48)]
    for n in range(3):
        palette += [(0, 0, 0), (24, 28, 40), (200, 204, 216), ACCENTS[n]] + [(0, 0, 0)] * 12
        base, ox = 16 * n, 48 * n
        for y in range(48):
            for x in range(48):
                px[y][ox + x] = base + (2 if min(x, y, 47 - x, 47 - y) < 2 else 1)   # light border, dark fill
        glyph, s = DIGITS[n + 1], 6                     # 3x5 glyph at 6x scale = 18x30
        gx, gy = ox + (48 - 3 * s) // 2, (48 - 5 * s) // 2
        for r, row in enumerate(glyph):
            for col, bit in enumerate(row):
                if bit == "1":
                    for y in range(s):
                        for x in range(s):
                            px[gy + r * s + y][gx + col * s + x] = base + 3
    dest = pathlib.Path(dest or ROOT / "out/corners_placeholder.png")
    dest.parent.mkdir(parents=True, exist_ok=True)
    indexed_png.write(dest, 144, 48, px, palette)
    return dest


if __name__ == "__main__":
    print("wrote", main(sys.argv[1] if len(sys.argv) > 1 else None))
