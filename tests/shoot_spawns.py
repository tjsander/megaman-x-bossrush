"""Screenshot spawn points: python3 tests/shoot_spawns.py OUTDIR CELLX,CELLY:HOLDS:CONFIRM:NAME ...
HOLDS is a '+'-joined list of buttons held during the pick (l, r, x, a) or '-' for none."""
import os, subprocess, sys, tempfile
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
tmpl = open(os.path.join(ROOT, "tests/shoot_spawn.lua")).read()
out = sys.argv[1]; os.makedirs(out, exist_ok=True)
for spec in sys.argv[2:]:
    cell, holds, confirm, name = spec.split(":")
    cx, cy = cell.split(",")
    hold = "{" + ",".join(f"{h}=true" for h in holds.split("+") if h != "-") + "}"
    lua = tmpl.replace("CELL_X", cx).replace("CELL_Y", cy).replace("HOLD_BUTTONS", hold) \
              .replace("CONFIRM", f'"{confirm}"').replace("WAIT", os.environ.get("WAIT", "90")) \
              .replace("WALK_MODE", "true" if os.environ.get("SHOTS") else "false") \
              .replace("SHOT_LIST", os.environ.get("SHOTS", "0"))
    with tempfile.NamedTemporaryFile("w", suffix=".lua", delete=False) as f:
        f.write(lua)
    res = subprocess.run([os.path.join(ROOT, "tools/bin/mesen"), "--testrunner",
                          os.path.join(ROOT, "out/mmx-bossrush.sfc"), f.name],
                         capture_output=True, text=True, timeout=300)
    os.unlink(f.name)
    pos = [l for l in res.stdout.splitlines() if l.startswith(("POS", "TIMEOUT"))]
    png = [l for l in res.stdout.splitlines() if l.startswith("PNG ")]
    if not pos:
        print(name, "no output: " + res.stdout[-300:] + res.stderr[-300:])
    for k, (p_, img) in enumerate(zip(pos, png)):
        print(name, p_)
        suffix = "" if len(png) == 1 else f"_{k}"
        open(os.path.join(out, name + suffix + ".png"), "wb").write(bytes.fromhex(img[4:]))
