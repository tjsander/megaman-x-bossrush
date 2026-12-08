# Mega Man X Boss Rush (boss practice hack)

A patch for **Mega Man X (US, v1.1)** that lets you fight any boss on demand. You start with everything, pick a boss on stage select, and start at its door. After the fight, you go straight back to stage select.

No ROM is included. Apply the patch to your own dump of the cartridge. The patch is attached to each [release](../../releases).

**For ROM hackers:** everything we learned about the original game (RAM map, routines, the 29-byte spawn record, boss-door checkpoint limits, stage select, title screen text, pitfalls) is in [`docs/MEGA_MAN_X_US_V1.1_TECHNICAL_REFERENCE.md`](docs/MEGA_MAN_X_US_V1.1_TECHNICAL_REFERENCE.md). Reusable tools from this project live in [snes-hack-kit](https://github.com/tjsander/snes-hack-kit).

## What it changes

- **The title screen and Option Mode work as before,** with "BOSS RUSH" added under the logo. **Start Game** skips the intro stage and goes straight to stage select.
- **You always have the full loadout:** all 8 weapons, 4 full sub-tanks, 8 heart tanks, all 4 armor parts and the Hadouken. It's refilled every time you pick a stage.
- **Each boss starts at its door.** If you die, you respawn at the door.
- **After a boss, you go straight back to stage select.** There's no weapon-get screen and no password screen.
- **Exit (ESCAPE.U in the pause menu) always works,** whether or not you've beaten the stage.

## Controls on stage select

| Pick | B or Y | A |
|---|---|---|
| A Maverick portrait | That Maverick, in his own stage | His rematch in Sigma's fortress |
| Upper-left corner | Vile (fortress 1) | Bospider (fortress 1) |
| Upper-right corner | Rangda Bangda (fortress 2) | same as B |
| Lower-left corner | D-Rex (fortress 3) | same as B |
| Lower-right corner | Velguarder, Sigma and Wolf Sigma, in sequence (fortress 4) | same as B |

A Maverick's own weapon is removed when you pick his stage, because the game treats owning a boss's weapon as having beaten him. In the fortress you have all 8 weapons.

**Where each rematch starts:**

| Fortress stage | Maverick (start point) |
|---|---|
| 1 | Boomer Kuwanger (at his door) |
| 2 | Chill Penguin, Storm Eagle (at their doors) |
| 3 | Armored Armadillo (stage start, right outside his door), Sting Chameleon, Spark Mandrill, Launch Octopus, Flame Mammoth (at their doors) |

Hadouken: at full health, press down, down-forward, forward, then fire.

## Corner art

The upper-left, upper-right and lower-left squares on stage select show replaceable art. The placeholders are numbered panels: 1, 2 and 3. The art is drawn as sprites over the original panels, so the cursor still draws on top of it. The game turns sprites off during the screen's opening effect, so the original panels' insides are cleared: the corners show as empty frames until the effect ends and the art appears. The art is one image, `art/corners.png`. The `art/` folder is not in the repo: without it, the build uses the numbered placeholder (written to `out/corners_placeholder.png`, a good starting point to copy to `art/corners.png`). The image:

- **Size:** 144×48 pixels, the three 48×48 corners side by side. x 0–47 is the upper-left corner, x 48–95 the upper-right, x 96–143 the lower-left.
- **Colours:** at most 15 per corner, plus transparent. A corner with more is reduced automatically: the build merges its least-used colours into the closest ones, prints each merge, and writes `out/corners_preview.png` showing the result as the game draws it. Use any colours anywhere: the build makes each corner's palette from the colours that corner uses. They're rounded to the SNES's 5 bits per channel, so very close shades become one colour (and count once).
- **Transparency:** fully or mostly transparent pixels (alpha below 50%) show the empty panel behind. In an indexed PNG, that's the palette's transparent colour.
- **Colour mode:** indexed, RGB or RGBA PNG, 8 bits per channel, all work.

To edit it in Aseprite, open `art/corners.png`, draw, save as PNG and run `python3 build.py`.

The build converts the image into SNES tiles and palettes, and stops with a message if the size or colour mode is wrong. On screen the art uses sprite tiles 256–447 and sprite palettes 5–7. `python3 scripts/make_corner_placeholder.py [path]` writes the placeholder (default `out/corners_placeholder.png`); it never touches `art/`.

## Applying the patch

You need a clean, headerless dump of the US v1.1 cartridge. SHA-1: `c65216760ba99178100a10d98457cf11496c2097`.

1. Apply `mmx-bossrush.bps` with any BPS patcher, such as [Flips](https://github.com/Alcaro/Flips) or an online patcher.
2. Or use RetroArch's soft-patching: put the `.bps` next to the ROM and give it the same name as the ROM, for example `Mega Man X (U) (V1.1) [!].bps`.

The patch has been tested in Mesen 2 (headless) and RetroArch with the bsnes core. It hasn't been tested on real hardware yet.

## Building from source

Tools, expected in `tools/bin/` (gitignored):
- **Asar 1.91** (`tools/bin/asar`): the assembler.
- **Flips** (`tools/bin/flips`): makes the BPS patch.
- **Mesen 2.1.1** (`tools/bin/mesen`, a wrapper that sets `DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1`, without which Mesen aborts on some Linux systems): used for testing.

```
python3 build.py [path/to/clean.smc]     # writes out/mmx-bossrush.sfc and out/mmx-bossrush.bps
python3 tests/run_tests.py               # headless test suite, about 20 minutes
```

`build.py` checks the ROM's SHA-1 before patching. With no path given, it looks for `Mega Man X (U) (V1.1) [!].smc` in the project folder.

## Project layout

| Path | What it is |
|---|---|
| `src/main.asm` | The whole patch: hooks, loadout, spawn tables and custom spawn points |
| `build.py` | Checks the ROM, assembles, fixes the checksum, writes the ROM and the BPS |
| `tests/run_tests.py` | Test suite: every stage-select pick, return to stage select, Exit, the stage-select screen and Hadouken |
| `tests/*.lua` | Mesen scripts used by the suite, plus older probes. All of them only print, and none need file access |
| `art/corners.png` | Your corner art, kept local and gitignored (see "Corner art") |
| `scripts/make_corner_placeholder.py` | Writes the numbered placeholder corner art (the build's fallback) |
| `scripts/indexed_png.py` | Reads and writes indexed PNGs for the corner art, standard library only |
| `scripts/state2spawn.py` | Turns a RetroArch save state, taken where X should start, into a spawn record |
| `scripts/dis65816.py` | A small 65816 disassembler for reading the ROM |
| `docs/MEGA_MAN_X_US_V1.1_TECHNICAL_REFERENCE.md` | Clean reference of all findings about the original ROM |
| `notes/ram-map.md` | The chronological lab notebook behind it, including dead ends |
| `notes/datacrystal/` | The findings formatted for the Data Crystal wiki |
| `llms.txt` | Index of this repo for language models and search tools |
| `notes/practice-rom.md` | Notes on Myriachan's practice ROM (Japanese version), used as a reference |

## Adding a start point

1. In RetroArch, play to where X should start, standing on the ground, and save a state.
2. Run `python3 scripts/state2spawn.py <state file>`. It prints a 29-byte spawn record.
3. Add the record to that stage's spawn list in `src/main.asm`.

The record must take the index of one of the game's own checkpoints *before* that boss. Don't append it after the game's own records. A boss door plays its intro only while the checkpoint number is below a per-door limit (table `$86:E452`). Above it, the camera locks up wrong and pans X off the screen. See section 5 of the technical reference.

## Credits and legal

Mega Man X is © Capcom. This project contains no ROM data beyond short patch bytes and is not affiliated with Capcom. You need your own copy of the game.
