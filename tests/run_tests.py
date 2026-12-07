#!/usr/bin/env python3
"""Run the headless Mesen tests against out/mmx-bossrush.sfc and check the results."""
import os, pathlib, re, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
ROM = ROOT / "out/mmx-bossrush.sfc"

def rd(d, a, n=2):
    o = ((a >> 16) & 0x7F) * 0x8000 + (a & 0x7FFF)
    return int.from_bytes(d[o:o + n], "little")

def expected_spawn_x(d, stage, cp):
    base = 0x86A780
    rec = rd(d, base + rd(d, base + 2 * stage) + 2 * cp)
    return rd(d, base + rec + 3)

def main():
    d = ROM.read_bytes()
    template = (ROOT / "tests/test_mavericks.lua").read_text()
    tmp = pathlib.Path(os.environ.get("TMPDIR", "/tmp")) / "mmx_test_cell.lua"
    out = ""
    # stage -> cursor cell, from the game's own tables at $86:9B79 (x) and $86:9B82 (y)
    xs = [d[((0x869B79 >> 16) & 0x7F) * 0x8000 + (0x9B79 & 0x7FFF) + i] for i in range(8)]
    ys = [d[((0x869B82 >> 16) & 0x7F) * 0x8000 + (0x9B82 & 0x7FFF) + i] for i in range(8)]
    # corners: (cell) -> (fortress stage, spawn point)
    corners = {(0, 0): (0x09, 1), (3, 0): (0x0A, 3), (0, 3): (0x0B, 5), (3, 3): (0x0C, 0)}
    # A on a portrait: fortress rematch. (cell) -> (fortress stage, spawn point)
    rematches = {(1, 0): (0x0B, 3), (2, 3): (0x0B, 1), (0, 1): (0x0B, 0), (3, 1): (0x0B, 4),  # 01-04
                 (0, 2): (0x0A, 5), (1, 3): (0x0B, 2), (3, 2): (0x09, 5), (2, 0): (0x0A, 0),  # 05-08
                 (0, 0): (0x09, 4)}  # A on the upper-left corner: Bospider's door
    cases = [(x, y, "b") for x, y in list(zip(xs, ys)) + list(corners)] + [(x, y, "a") for x, y in rematches]
    for x, y, btn in cases:
        if True:
            tmp.write_text(template.replace("CELL_X", str(x)).replace("CELL_Y", str(y)).replace("CONFIRM_BTN", f'"{btn}"'))
            if btn == "a":
                res0 = subprocess.run([str(ROOT / "tools/bin/mesen"), "--testrunner", str(ROM), str(tmp)],
                                      capture_output=True, text=True, timeout=300).stdout
                out += "\n".join("REMATCH" + l[4:] for l in res0.splitlines() if l.startswith("CELL")) + "\n"
                continue
            res = subprocess.run([str(ROOT / "tools/bin/mesen"), "--testrunner", str(ROM), str(tmp)],
                                 capture_output=True, text=True, timeout=300).stdout
            # keep one SELECT line overall
            if "SELECT" in out:
                res = "\n".join(l for l in res.splitlines() if not l.startswith("SELECT"))
            out += res + "\n"
    res = subprocess.run([str(ROOT / "tools/bin/mesen"), "--testrunner", str(ROM), str(ROOT / "tests/check_select_screen.lua")],
                         capture_output=True, text=True, timeout=300).stdout
    out += "\n".join(l for l in res.splitlines() if l.startswith("SCREEN")) + "\n"
    exit_tmpl = (ROOT / "tests/test_exit.lua").read_text()
    for cx, cy in [(1, 0), (3, 3)]:   # an unbeaten Maverick stage and the final stage
        tmp.write_text(exit_tmpl.replace("CELL_X", str(cx)).replace("CELL_Y", str(cy)))
        res = subprocess.run([str(ROOT / "tools/bin/mesen"), "--testrunner", str(ROM), str(tmp)],
                             capture_output=True, text=True, timeout=300).stdout
        out += "\n".join(l for l in res.splitlines() if l.startswith("EXIT")) + "\n"
    res = subprocess.run([str(ROOT / "tools/bin/mesen"), "--testrunner", str(ROM), str(ROOT / "tests/test_hadouken.lua")],
                         capture_output=True, text=True, timeout=300).stdout
    out += "\n".join(l for l in res.splitlines() if l.startswith("HADOUKEN")) + "\n"
    res = subprocess.run([str(ROOT / "tools/bin/mesen"), "--testrunner", str(ROM), str(ROOT / "tests/test_corners.lua")],
                         capture_output=True, text=True, timeout=300).stdout
    out += "\n".join(l for l in res.splitlines() if l.startswith(("CORNERTILES", "CORNERYS"))) + "\n"
    fails, seen = [], {}
    for line in out.splitlines():
        if line.startswith("POST"):
            print(line)
            if " select " not in line:
                fails.append(line)
        if line.startswith("EXIT"):
            print("pause-menu " + line)
            if not line.endswith(" select"):
                fails.append(line)
        if line.startswith("CORNERTILES"):
            ok = bytes.fromhex(line.split()[1]) == (ROOT / "out/corners_packed.bin").read_bytes()
            print(f"corner art tiles in VRAM {'ok' if ok else 'FAIL'}")
            if not ok:
                fails.append("corner art tiles in VRAM differ from out/corners_packed.bin")
        if line.startswith("CORNERYS"):
            parts = line.split()
            where, ys = parts[1], parts[2] if len(parts) > 2 else ""
            want = "E0" * 27 if where == "stage" else None
            ok = (ys == want) if want else (len(ys) == 54 and "E0" not in [ys[i:i + 2] for i in range(0, 54, 2)])
            print(f"corner sprites on {where}: {'hidden' if where == 'stage' else 'shown'} {'ok' if ok else 'FAIL'}")
            if not ok:
                fails.append(line)
        if line.startswith("HADOUKEN"):
            print(line)
            if " fired " not in line:
                fails.append(line)
        if line.startswith("SCREEN"):
            print("stage select " + line)
            m2 = re.match(r"SCREEN white=(\d+) of (\d+)", line)
            if not m2 or int(m2[1]) * 4 > int(m2[2]):
                fails.append("stage select screen not drawn: " + line)
        if line.startswith(("SELECT", "FAIL")) or "no-stage" in line:
            print(line)
        if line.startswith("FAIL"):
            fails.append(line)
        if line.startswith("SELECT"):
            b = [int(x, 16) for x in line.split()[1:]]  # $1F80-$1F9C
            if b[0x19] != 0xFF or b[0x1A] != 0x20 or b[0x1C] != 0xFF:
                fails.append(f"stage select loadout wrong: {line}")
            if any(b[0x08 + 2 * i] != 0xDC for i in range(8)):
                fails.append(f"stage select weapons wrong: {line}")
        mr = re.match(r"REMATCH (\d),(\d) stage=(\w\w) cp=(\w\w) x=(\w{4})", line)
        if mr:
            cell, stage, cp = (int(mr[1]), int(mr[2])), int(mr[3], 16), int(mr[4], 16)
            ok = (stage, cp) == rematches[cell]
            print(f"rematch (A) {cell}: stage={stage:02X} cp={cp} {'ok' if ok else 'FAIL'}")
            if not ok:
                fails.append(line)
            continue
        m = re.match(r"CELL (\d),(\d) stage=(\w\w) cp=(\w\w) x=(\w{4}) (.*)", line)
        if m:
            stage, cp, x = int(m[3], 16), int(m[4], 16), int(m[5], 16)
            b = [int(v, 16) for v in m[6].split()]
            cell = (int(m[1]), int(m[2]))
            if cell in corners:
                want_stage, want_cp = corners[cell]
                ok = stage == want_stage and cp == want_cp and abs(x - expected_spawn_x(d, stage, cp)) < 0x40 \
                     and all(b[0x08 + 2 * i] == 0xDC for i in range(8)) and b[0x1A] == 0x20
                print(f"corner {cell}: stage={stage:02X} cp={cp} x={x:04X} {'ok' if ok else 'FAIL'}")
                if not ok:
                    fails.append(line)
                continue
            if not 1 <= stage <= 8 or stage in seen:
                continue
            seen[stage] = True
            want_x = expected_spawn_x(d, stage, 2)
            slot = b[0x08 + 2 * (stage - 1)]
            others = [b[0x08 + 2 * i] for i in range(8) if i != stage - 1]
            ok = cp == 2 and abs(x - want_x) < 0x40 and slot & 0x40 == 0 and all(o == 0xDC for o in others) \
                 and b[0x03:0x07] == [0x8E] * 4 and b[0x1A] == 0x20
            print(f"stage {stage:02X}: cp={cp} x={x:04X} (spawn {want_x:04X}) own-weapon={slot:02X} {'ok' if ok else 'FAIL'}")
            if not ok:
                fails.append(line)
    missing = [s for s in range(1, 9) if s not in seen]
    if missing:
        fails.append(f"stages never reached: {missing}")
    print("PASS" if not fails else f"FAIL ({len(fails)})")
    for f in fails:
        print("  ", f)
    sys.exit(1 if fails else 0)

if __name__ == "__main__":
    main()
