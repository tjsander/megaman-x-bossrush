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
    """art/corners.bin is a 16x12-tile sheet (editable in YY-CHR); the ROM holds only the three 6x6-tile
    corners, row by row: upper-left, upper-right, lower-left (see README.md, "Corner art")."""
    sheet = (ROOT / "art/corners.bin").read_bytes()
    if len(sheet) != 16 * 12 * 32:
        sys.exit(f"art/corners.bin must be {16 * 12 * 32} bytes (a 16x12-tile 4bpp sheet), not {len(sheet)}")
    pal = (ROOT / "art/corners.pal").read_bytes()
    if len(pal) != 96:
        sys.exit(f"art/corners.pal must be 96 bytes (3 palettes x 16 colours), not {len(pal)}")
    packed = bytearray()
    for cx, cy in ((0, 0), (6, 0), (0, 6)):
        for r in range(6):
            start = ((cy + r) * 16 + cx) * 32
            packed += sheet[start:start + 6 * 32]
    (out / "corners_packed.bin").write_bytes(packed)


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
