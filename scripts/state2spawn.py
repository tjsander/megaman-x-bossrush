"""Build a spawn record from a save state taken where X should spawn.

Usage: python3 scripts/state2spawn.py STATEFILE [--rom ROM]

Works with RetroArch states (plain, RASTATE container, or rzip-compressed) from any core that stores
WRAM as a raw 128 KiB block (bsnes, Snes9x, Mesen-S), and with any other file that has WRAM in it raw.
WRAM is found by looking for the progress block ($7E:1F70-$1F9F) and checked for consistency.

Spawn record layout (29 bytes, read by $80:9DA3, $80:E601 and $80:E678):
  0-2   -> $1F08-$1F0A  stage event state (byte 0 = scroll-region index; live values work)
  3-6   X x, y          ($0BAD; y = camera top, since X beams in from there and drops to the floor.
                        Using X's standing y makes the beam start inside the floor and fall through it.)
  7-10  camera x, y     ($00B4, $00B6)
  11-14 BG2 x, y        ($00B8, $00BA)
  15-22 scroll limits   ($1E56, $1E58, $1E5A, $1E5C)
  23-26 BG2 limits      ($1E92, $1E94)
  27    graphics set    (JSL $8180E3; not kept in RAM: copied from the stage's nearest earlier record)
  28    -> $64          (overwritten during play: copied from the nearest earlier record)
"""
import pathlib, struct, sys, zlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
DEFAULT_ROM = ROOT / "Mega Man X (U) (V1.1) [!].smc"


def unpack(data):
    """Undo RetroArch's rzip compression and RASTATE container, if present."""
    if data.startswith(b"#RZIPv"):
        chunk = struct.unpack_from("<I", data, 8)[0]
        total = struct.unpack_from("<Q", data, 12)[0]
        out, pos = bytearray(), 20
        while pos < len(data) and len(out) < total:
            n = struct.unpack_from("<I", data, pos)[0]
            out += zlib.decompress(data[pos + 4:pos + 4 + n])
            pos += 4 + n
        data = bytes(out)
    if data.startswith(b"RASTATE"):
        pos, blocks = 8, {}
        while pos + 8 <= len(data):
            tag, n = data[pos:pos + 4], struct.unpack_from("<I", data, pos + 4)[0]
            blocks[tag] = data[pos + 8:pos + 8 + n]
            pos += 8 + ((n + 7) & ~7)
        data = blocks.get(b"MEM ", data)
    return data


def find_wram(data):
    """Find a 128 KiB WRAM image by the progress block's shape. Returns the offset of $7E:0000."""
    hits = []
    start = 0
    while True:
        # $1F99-$1F9C never change in this hack: upgrades FF, max HP 20, skip-intro 04, hearts FF
        i = data.find(b"\xff\x20\x04\xff", start)
        if i < 0:
            break
        start = i + 1
        base = i - 0x1F99
        if base < 0 or base + 0x20000 > len(data):
            continue
        w = data[base:base + 0x20000]
        stage, maxhp = w[0x1F7A], w[0x1F9A]
        if 1 <= stage <= 0x0C and 0x10 <= maxhp <= 0x20 and w[0x1F81] < 8:
            hits.append(base)
    if not hits:
        sys.exit("No WRAM image found. Was the state taken during a stage of the patched game, ?")
    if len(hits) > 1:
        print(f"note: {len(hits)} candidate WRAM images; using the first", file=sys.stderr)
    return hits[0]


def rom_records(rom, stage):
    o = lambda a: ((a >> 16) & 0x7F) * 0x8000 + (a & 0x7FFF)
    w = lambda a: rom[o(a)] | rom[o(a) + 1] << 8
    base = 0x86A780
    lst = base + w(base + 2 * stage)
    counts = [4, 3, 3, 3, 3, 3, 3, 3, 3, 5, 4, 6, 1]
    return [rom[o(base + w(lst + 2 * i)):o(base + w(lst + 2 * i)) + 29] for i in range(counts[stage])]


def main():
    args = sys.argv[1:]
    rom_path = DEFAULT_ROM
    if "--rom" in args:
        k = args.index("--rom"); rom_path = pathlib.Path(args[k + 1]); del args[k:k + 2]
    if len(args) != 1:
        sys.exit(__doc__)
    data = unpack(pathlib.Path(args[0]).read_bytes())
    base = find_wram(data)
    w = data[base:base + 0x20000]
    b = lambda a: w[a]
    h = lambda a: w[a] | w[a + 1] << 8
    stage, cp, x, y = b(0x1F7A), b(0x1F81), h(0x0BAD), h(0x0BB0)
    recs = rom_records(pathlib.Path(rom_path).read_bytes(), stage)
    # nearest earlier record = the checkpoint the player last passed
    ref = recs[min(cp, len(recs) - 1)]
    rec = bytes([b(0x1F08), b(0x1F09), b(0x1F0A)]) + struct.pack(
        "<HHHHHHHHHHHH", x, h(0xB6), h(0xB4), h(0xB6), h(0xB8), h(0xBA),
        h(0x1E56), h(0x1E58), h(0x1E5A), h(0x1E5C), h(0x1E92), h(0x1E94)) + bytes([ref[27], ref[28]])
    print(f"stage {stage:02X}, last checkpoint {cp}, X at {x:04X},{y:04X}, camera {h(0xB4):04X},{h(0xB6):04X}")
    print("record: " + " ".join(f"{v:02X}" for v in rec))
    print("asm:    db " + ",".join(f"${v:02X}" for v in rec))


if __name__ == "__main__":
    main()
