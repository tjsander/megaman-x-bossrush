#!/usr/bin/env python3
"""Write placeholder corner art: art/corners.bin (tiles) and art/corners.pal (palettes).

Replace these two files with your own art; see "Corner art" in README.md for the format.

corners.bin: SNES 4bpp tiles, 6144 bytes = a sheet 16 tiles wide and 12 tiles tall (128x96 pixels),
             loaded as-is into sprite VRAM tiles 256-447. Each corner is a 48x48 area (6x6 tiles):
               upper-left corner  -> sheet tiles x 0-5,  y 0-5
               upper-right corner -> sheet tiles x 6-11, y 0-5
               lower-left corner  -> sheet tiles x 0-5,  y 6-11
             The rest of the sheet is unused. Colour 0 is transparent (the panel behind shows through).
corners.pal: 3 palettes of 16 SNES colours (BGR555, little-endian) = 96 bytes, one per corner, same order.
"""
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
SHEET_W, SHEET_H = 128, 96
ORIGINS = [(0, 0), (48, 0), (0, 48)]          # pixel origin of each corner in the sheet

# 3x5 digit glyphs, drawn scaled up
DIGITS = {
    1: ["010", "110", "010", "010", "111"],
    2: ["111", "001", "111", "100", "111"],
    3: ["111", "001", "011", "001", "111"],
}


def bgr555(r, g, b):
    return (r >> 3) | ((g >> 3) << 5) | ((b >> 3) << 10)


def palettes():
    accents = [(232, 72, 72), (72, 200, 104), (88, 136, 248)]
    out = bytearray()
    for acc in accents:
        cols = [(0, 0, 0), (24, 28, 40), (200, 204, 216), acc] + [(0, 0, 0)] * 12
        for c in cols:
            out += bgr555(*c).to_bytes(2, "little")
    return bytes(out)


def draw():
    px = [[0] * SHEET_W for _ in range(SHEET_H)]
    for n, (ox, oy) in enumerate(ORIGINS, start=1):
        for y in range(48):
            for x in range(48):
                edge = min(x, y, 47 - x, 47 - y)
                if edge < 2:
                    c = 2                      # light border
                else:
                    c = 1                      # dark fill
                px[oy + y][ox + x] = c
        glyph, s = DIGITS[n], 6                # 3x5 glyph at 6x scale = 18x30
        gx, gy = ox + (48 - 3 * s) // 2, oy + (48 - 5 * s) // 2
        for r, row in enumerate(glyph):
            for col, bit in enumerate(row):
                if bit == "1":
                    for y in range(s):
                        for x in range(s):
                            px[gy + r * s + y][gx + col * s + x] = 3
    return px


def to_4bpp(px):
    out = bytearray()
    for ty in range(SHEET_H // 8):
        for tx in range(SHEET_W // 8):
            planes = [[0] * 8 for _ in range(4)]
            for y in range(8):
                for x in range(8):
                    c = px[ty * 8 + y][tx * 8 + x]
                    for p in range(4):
                        if c >> p & 1:
                            planes[p][y] |= 0x80 >> x
            for y in range(8):
                out += bytes([planes[0][y], planes[1][y]])
            for y in range(8):
                out += bytes([planes[2][y], planes[3][y]])
    return bytes(out)


def main():
    art = ROOT / "art"
    art.mkdir(exist_ok=True)
    tiles = to_4bpp(draw())
    assert len(tiles) == 6144
    (art / "corners.bin").write_bytes(tiles)
    (art / "corners.pal").write_bytes(palettes())
    print("wrote art/corners.bin (6144 bytes) and art/corners.pal (96 bytes)")


if __name__ == "__main__":
    main()
