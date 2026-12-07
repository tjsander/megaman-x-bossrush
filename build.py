#!/usr/bin/env python3
"""Build the boss-practice ROM and BPS patch from a clean US v1.1 dump.

usage: python3 build.py [path/to/clean.smc]
outputs: out/mmx-bossrush.sfc, out/mmx-bossrush.bps
"""
import hashlib, pathlib, shutil, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parent
CLEAN_SHA1 = "c65216760ba99178100a10d98457cf11496c2097"  # Mega Man X (U) (V1.1), headerless
ASAR = ROOT / "tools/bin/asar"
FLIPS = ROOT / "tools/bin/flips"

def pack_corner_art(out):
    """Convert art/corners.png (see README.md, "Corner art") into what the ROM loads:
    out/corners_packed.bin, the three corners as 4bpp tiles (6 rows of 6 tiles each, upper-left,
    upper-right, lower-left), and out/corners.pal, three 16-colour BGR555 palettes."""
    sys.path.insert(0, str(ROOT / "scripts"))
    import indexed_png
    path = ROOT / "art/corners.png"
    try:
        w, h, px = indexed_png.read_rgba(path)
    except (OSError, indexed_png.PngError) as e:
        sys.exit(f"{path.relative_to(ROOT)}: {e}")
    if (w, h) != (144, 48):
        sys.exit(f"art/corners.png must be 144x48 (three 48x48 corners side by side), not {w}x{h}")
    names = ("upper-left", "upper-right", "lower-left")
    # Each corner gets its own 16-colour palette, built from the colours it uses: colour 0 is transparent,
    # then up to 15 colours, in order of first appearance. Colours are rounded to the SNES's 5 bits.
    snes = lambda r, g, b: (r >> 3) | (g >> 3) << 5 | (b >> 3) << 10
    pal, idx = b"", [[0] * 144 for _ in range(48)]
    for c in range(3):
        colours = []
        for y in range(48):
            for x in range(48 * c, 48 * c + 48):
                r, g, b, a = px[y][x]
                if a < 128:
                    continue                                    # transparent
                v = snes(r, g, b)
                if v not in colours:
                    colours.append(v)
                idx[y][x] = colours.index(v) + 1
        if len(colours) > 15:
            sys.exit(f"art/corners.png: the {names[c]} corner (x {48 * c}-{48 * c + 47}) uses {len(colours)} colours "
                     f"after rounding to SNES colours; the limit is 15 plus transparent")
        pal += b"".join(v.to_bytes(2, "little") for v in [0] + colours + [0] * (15 - len(colours)))
    packed = bytearray()
    for c in range(3):
        for ty in range(6):
            for tx in range(6):
                planes = [[0] * 8 for _ in range(4)]
                for y in range(8):
                    for x in range(8):
                        v = idx[ty * 8 + y][48 * c + tx * 8 + x]
                        for p in range(4):
                            if v >> p & 1:
                                planes[p][y] |= 0x80 >> x
                packed += bytes(b for y in range(8) for b in (planes[0][y], planes[1][y]))
                packed += bytes(b for y in range(8) for b in (planes[2][y], planes[3][y]))
    (out / "corners_packed.bin").write_bytes(packed)
    (out / "corners.pal").write_bytes(pal)


def main():
    clean = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "Mega Man X (U) (V1.1) [!].smc"
    data = clean.read_bytes()
    if hashlib.sha1(data).hexdigest() != CLEAN_SHA1:
        sys.exit(f"{clean}: not a clean headerless US v1.1 ROM (SHA-1 mismatch)")
    out = ROOT / "out"; out.mkdir(exist_ok=True)
    pack_corner_art(out)
    rom = out / "mmx-bossrush.sfc"
    shutil.copyfile(clean, rom)
    subprocess.run([str(ASAR), "--fix-checksum=on", str(ROOT / "src/main.asm"), str(rom)], check=True)
    bps = out / "mmx-bossrush.bps"
    bps.unlink(missing_ok=True)
    subprocess.run([str(FLIPS), "--create", "--bps", str(clean), str(rom), str(bps)], check=True,
                   stdout=subprocess.DEVNULL)
    print(f"built {rom.relative_to(ROOT)} and {bps.relative_to(ROOT)}")

if __name__ == "__main__":
    main()
