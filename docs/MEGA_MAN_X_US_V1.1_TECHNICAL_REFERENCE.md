# Mega Man X (SNES, USA v1.1) — technical reference for ROM hackers

Reverse-engineering findings for **Mega Man X** (Super Nintendo / Super Famicom, Capcom, 1993; Japanese title
**Rockman X**, often abbreviated **MMX** or **MMX1**), gathered while building the
[megaman-x-bossrush](../README.md) practice hack. Covers the RAM map, ROM routines, the spawn/checkpoint record
format, boss doors, stage select, the title screen, the NMI, and pitfalls hit along the way.

Keywords: Mega Man X, Megaman X, Rockman X, MMX, SNES, Super Nintendo, 65816, ROM hack, romhacking, RAM map,
ROM map, disassembly, LoROM, Asar, checkpoint, spawn point, respawn, stage select, boss door, boss rush,
practice ROM, password, weapon, sub-tank, heart tank, Hadouken, Sigma fortress, Vile, Bospider, Rangda Bangda,
D-Rex, Velguarder, Wolf Sigma, Mesen, RetroArch save state.

## How to read this document

- **Target ROM:** Mega Man X (USA) **v1.1** (`MEGAMAN X`, header version byte `$01`), headerless, 1,572,864 bytes (1.5 MiB),
  SHA-1 `c65216760ba99178100a10d98457cf11496c2097`, CRC32 `ded53c64`, MD5 `df1cc0c8c8c4b61e3b834cc03366611c`.
  If your file is 512 bytes larger, it has a copier header: subtract `$200` from file offsets or strip the header.
- **Other versions:** USA v1.0 and Japanese *Rockman X* have code at different addresses. The progress block in
  RAM (`$7E:1F70`–`$1F9F`) has the same layout in Japanese v1.0 (checked by reference counts); other RAM is unchecked.
- **Address notation:** `$BB:AAAA` is a SNES CPU address (LoROM). File offset (headerless) =
  `(BB & $7F) * $8000 + (AAAA & $7FFF)`. Example: `$80:951C` → file `0x00151C`; `$86:A780` → `0x032780`.
  RAM addresses written `$1F7A` mean `$7E:1F7A`.
- **Status:** every entry below was **verified** on US v1.1 by reading the code and/or watching it live in the
  Mesen 2 debugger, unless it is marked **inferred**.
- Variable names like `NewGame` or `StagePicked` are this hack's labels, not names from the game.

---

## 1. Stage and weapon IDs

The current stage is `$1F7A`. Stage IDs double as the weapon slot order.

| ID | Stage | Weapon slot address |
|---|---|---|
| `$00` | Intro highway stage | — |
| `$01` | Launch Octopus | `$1F88` |
| `$02` | Sting Chameleon | `$1F8A` |
| `$03` | Armored Armadillo | `$1F8C` |
| `$04` | Flame Mammoth | `$1F8E` |
| `$05` | Storm Eagle | `$1F90` |
| `$06` | Spark Mandrill | `$1F92` |
| `$07` | Boomer Kuwanger | `$1F94` |
| `$08` | Chill Penguin | `$1F96` |
| `$09` | Sigma stage 1 (Vile, Boomer Kuwanger rematch, Bospider) | — |
| `$0A` | Sigma stage 2 (Chill Penguin and Storm Eagle rematches, Rangda Bangda) | — |
| `$0B` | Sigma stage 3 (Armadillo, Chameleon, Mandrill, Octopus, Mammoth rematches, D-Rex) | — |
| `$0C` | Sigma stage 4 (Velguarder, Sigma, Wolf Sigma) | — |

Weapon slot for stage *n* (1–8) = `$1F88 + 2 × (n − 1)`. Before a game starts, `$1F7A` also holds title/boot
state values (`$10`, `$23`, `$24` seen).

**There is no separate "boss beaten" flag.** Bit 6 (`$40`) of a stage's weapon slot means both "weapon owned" and
"boss beaten". Giving a weapon removes that stage's boss and marks it cleared on stage select. To give a full
loadout and still fight a boss, clear the weapon slot of the stage being entered.

---

## 2. RAM map (US v1.1)

### 2.1 Progress block `$7E:1F70`–`$7E:1F9F` (48 bytes; saved in the password)

| Address | Meaning | Status |
|---|---|---|
| `$1F7A` | Current stage ID (table in §1) | verified |
| `$1F7B` | Fortress sub-stage. The password screen is skipped when it is 4 (final stage) | verified (that use) |
| `$1F7C` | Fortress progress flags. Bit 6 (`$40`) = "Sigma's fortress appears" scene already shown | verified (bit 6) |
| `$1F7D` | Fortress stage event flag. In Sigma stage 1, `$01` = the Vile/Zero scene has played; Vile then starts his fight at once | verified |
| `$1F7E` | Bit 7 (`$80`) = Hadouken obtained. Low bits: Hadouken capsule visit count. Saved in the password | verified |
| `$1F7F` | Nonzero forces the stage to start at checkpoint 3 (read at `$80:9965`) | verified (code) |
| `$1F80` | Lives (`$02` on a new game) | verified |
| `$1F81` | Current checkpoint index (index into the stage's spawn list, §4). Boss doors compare it with a limit (§5) | verified |
| `$1F82` | Set to `$01` on a new game | value only |
| `$1F83`–`$1F86` | Sub-tanks: `$80` = owned, low bits = energy (`$8E` = owned and full) | inferred |
| `$1F88`–`$1F96` (even) | Weapon slots for stages 1–8: bit 6 = owned / boss beaten, low bits = ammo (`$DC` = owned and full) | verified |
| `$1F98` | Set to `$DC` on a new game (buster or a ninth slot) | value only |
| `$1F99` | Upgrades bitfield (armor parts and more; `$FF` = everything). Saved in the password | verified (in password) |
| `$1F9A` | Max HP: `$10` base, +2 per heart tank, `$20` max | verified |
| `$1F9B` | Nonzero: "Game Start" goes to stage select instead of the intro stage (checked at `$80:9562`) | verified |
| `$1F9C` | Heart tanks bitfield, one bit per heart. Saved in the password | verified (in password) |

A complete "everything" block (all weapons full, 4 full sub-tanks, 8 hearts, all armor, Hadouken):
see `LoadoutTable` in [`src/main.asm`](../src/main.asm).

### 2.2 Other RAM

| Address | Meaning |
|---|---|
| `$7E:00A1` | Nonzero: upload the palette buffer `$7E:0300`–`$04FF` to CGRAM at the next NMI |
| `$7E:00A7` | Controller 1 held, low byte: A `$80`, X `$40`, L `$20`, R `$10` |
| `$7E:00A8` | Controller 1 held, high byte: B `$80`, Y `$40`, Select `$20`, Start `$10`, then the d-pad |
| `$7E:00AB`–`$00AC` | Controller 1 newly pressed, same layout as `$00A7`–`$00A8` |
| `$7E:00B3` | Screen brightness shadow; the NMI copies it to `$2100` every frame (`$80` = forced blank) |
| `$7E:00B4`–`$00B5` | Camera X (BG1 scroll) |
| `$7E:00B6`–`$00B7` | Camera Y (BG1 scroll) |
| `$7E:00C2` | `$4200` (NMI/IRQ/auto-joypad enable) shadow |
| `$7E:00C3` | `$420C` (HDMA enable) shadow; the NMI writes it every frame |
| `$7E:00D1` | Top-level mode: `$00` title/attract, `$02` in game |
| `$7E:00D2` | Game sub-mode (handler table `$80:9544`): `$00` new game / stage select; `$02` and `$04` load and run the stage |
| `$7E:00D3`–`$00D4` | Sub-steps of `$00D2` |
| `$7E:0BAD`–`$0BAE` | X's x-position |
| `$7E:0700`–`$091F` | OAM buffer, sent to OAM every frame by the NMI |
| `$7E:1E49` | Stage select state: `$00` setup, `$02` opening "unfold" effect, `$04` taking input, `$06` stage picked (stage select uses D = `$1E48`) |
| `$7E:1E4B` | Stage select info panel mode (STAGE/MAP/SPEC), switched by the corner squares in the original |
| `$7E:1E4C` / `$1E4F` | Stage select cursor X / Y (0–3 each) |
| `$7E:1E56`–`$1E5D` | Current scroll limits (16-bit each). Each frame the horizontal ones ease toward the targets at `$1E5E`/`$1E60` (`$80:E1F5`, `$80:E235`) |
| `$7E:1EC8`+`$0A` | Pause menu cursor: left column 0–4, right column 5–9, Exit = 9 |
| `$7E:1F08`–`$1F0A` | Stage event state; byte 0 is the scroll region index. Loaded from spawn records |
| `$7E:1F23` | Bit 7 = stage cleared (set when a boss is defeated; starts the stage exit). Writing `$80` simulates a boss kill |
| `$7E:1F25` | A fade value (differs between otherwise identical states) |
| `$7E:1FA0` | Set after leaving a stage with Exit; skips the weapon-get screen |
| `$7E:FF87`–`$FF9E` | Never referenced by the game: safe scratch RAM for hacks |

---

## 3. ROM routines and data (US v1.1)

### 3.1 Game flow

| Address | What it does |
|---|---|
| `$80:94E7` | New game setup. At `$80:951C`: `LDA #$40 / STA $1F98` (`A9 40 8D 98 1F`) |
| `$80:9562` | `LDA $1F9B / BNE`: goes to stage select instead of the intro stage when `$1F9B` ≠ 0 |
| `$80:995D` | Stage start: `STZ $1F81 / LDA $1F7F` (`9C 81 1F AD 7F 1F`) — resets the checkpoint, then checks `$1F7F` |
| `$80:9BAD` | Stage exit handler. Calls the weapon-get screen (`JSR $AB9A`, guarded by the branch at `$80:9BD8`, `BNE`, skipped when `$1FA0` is set) and the password screen (`JSR $EFBE`, guarded by `$80:9BEE`, `BEQ`, skipped when `$1F7B` = 4) |
| `$80:9BF3` | After a stage: if all 8 bosses are beaten and `$1F7C` bit 6 is clear, sets stage `$09`, sets the bit and plays the "fortress appears" scene (`$80:9C07`) |
| `$80:C126` | Builds a bitmask of beaten bosses from bit 6 of the weapon slots |
| `$80:C706` / `$80:C93C` | Pause menu: `$80:C93C` returns whether Exit is allowed (only stages 01–08 whose boss is beaten; caller tests for zero) |
| `$80:F090` | Password encoder: reads `$1F99`, `$1F9C`, the weapon bits and `$1F7E` |
| `$84:AA10` | Boss defeated: sets bit 6 of `$1F88 + 2×(stage−1)`; `$84:AA32` then `INC $1F23` |
| `$84:AADD` | Stops a Maverick reappearing in his own stage (stages < `$09` only) |

### 3.2 Stage select

| Address | What it does |
|---|---|
| `$80:BCE1` | Stage select setup (state `$00`). Ends at `$80:BDF1` (`LDA #$0F / STA $00B3`, the fade-in brightness) while the screen is still blanked |
| `$80:BE39` | Confirm check: B or Y newly pressed (`AD AC 00 29 40 D0 07 AD AC 00 29 80 F0 03`) → `JSR $BFD2`. A, X, L and R are never read on this screen |
| `$80:BFDE` | Confirm dispatch table, one word per cell, index = y×4 + x, used by `JMP ($BFDE,X)` (handlers must be in bank `$80`). Corners: UL/UR/LL switch the info panel, LR enters the fortress |
| `$80:C023`–`$C041` | Each Maverick cell loads its stage ID (01–08) |
| `$80:C043` | `STA $1F7A / INC $01 / INC $01` (`8D 7A 1F E6 01 E6 01`): stores the picked stage and advances `$1E49` |
| `$86:9B79` / `$86:9B82` | Cursor X / Y for stages 01–08 (8 bytes each) |

Screen layout: BG mode 1. BG1 = portraits and panels (tilemap at VRAM word `$5000`, all 8 BG palettes in use);
BG2 = Sigma's face (`$5800`); BG3 = frame (`$0800`, 2bpp). Sprite palettes 0, 2, 5, 6 and 7 are unused on this
screen, and OAM buffer slots 96+ are never touched there. The game turns sprites off during the opening unfold
(`$1E49` = `$02`).

### 3.3 Title screen

- The title menu is BG3 text (tilemap at VRAM word `$0800`) in an 8×8 font whose tile numbers are ASCII codes
  (uppercase letters, digits, punctuation).
- It's drawn from text-id strings. Pointer table `$86:912B` (3 words: `$9349`, `$9375`, `$93A1`), one string per
  highlighted menu item (GAME START / PASS WORD / OPTION MODE).
- String format: records of `length, tilemap attribute, BG3 tilemap word address (2 bytes), characters…`;
  `$00` ends the string.
- Attributes: `$20` = priority + palette 0 (cyan), `$24` = palette 1 (orange, the highlighted item),
  `$2C` = palette 3 (gold).

### 3.4 NMI (vertical blank)

| Address | What it does |
|---|---|
| `$80:81E3` | DMA of the OAM buffer `$7E:0700`–`$091F` (544 bytes) to OAM, every frame |
| `$80:840C` | Writes `$420C` (HDMA enable) from `$00C3`, every frame |
| `$80:8421` | Writes `$2100` (brightness) from `$00B3`, every frame |

### 3.5 Free space (all `$FF` in the clean ROM)

| Range | Size |
|---|---|
| `$80:FBCD`–`$80:FFA3` | ~980 bytes (bank `$80`: needed for stage-select dispatch handlers) |
| `$86:FA44`–`$86:FFFF` | ~1.5 KiB |
| `$88:ECA7`–`$88:FFFF` | ~4.9 KiB |

---

## 4. Checkpoints and spawn points

### 4.1 Spawn table `$86:A780`

- 13 words (stages `$00`–`$0C`), each an offset **from `$86:A780`** to that stage's list.
- Each list is words, also offsets from `$86:A780`, one per checkpoint, each pointing to a **29-byte spawn record**.
- `$80:E68E` looks up the record for stage `$1F7A`, checkpoint `$1F81`. Records are read by `$80:9DA3`, `$80:E601`, `$80:E678`.

| Stage | Checkpoints | Notes |
|---|---|---|
| `$00` intro | 4 | |
| `$01`–`$08` Mavericks | 3 each | 0 start, 1 mid-stage, 2 the corridor before the boss door |
| `$09` Sigma 1 | 5 | 0 start, 1 the Vile fight, 2 interior (climb), 3 a locked desert screen (softlocks if spawned directly), 4 corridor before Bospider |
| `$0A` Sigma 2 | 4 | 0 start, 1 inside Chill Penguin's arena (post-Penguin respawn), 2 sky platform, 3 corridor before Rangda Bangda |
| `$0B` Sigma 3 | 6 | 0 start (right outside Armored Armadillo), 1 Sting Chameleon's door, 2 Spark Mandrill's door, 3 Launch Octopus's door, 4 pipe section, 5 corridor before D-Rex |
| `$0C` Sigma 4 | 1 | The shaft/chasm leading into the final boss sequence |

### 4.2 Spawn record format (29 bytes)

| Bytes | Meaning |
|---|---|
| 0–2 | Copied to `$1F08`–`$1F0A` (stage event state; byte 0 = scroll region) |
| 3–4 | X's x |
| 5–6 | X's y — **the camera top, not the floor**: X beams in from this height and drops. A y inside a platform makes X fall through it |
| 7–10 | Camera x, y (`$00B4`, `$00B6`) |
| 11–14 | BG2 x, y (`$00B8`, `$00BA`) |
| 15–22 | Scroll limits (`$1E56`, `$1E58`, `$1E5A`, `$1E5C`) |
| 23–26 | BG2 limits (`$1E92`, `$1E94`) |
| 27 | Start-up routine index, passed to `$81:80E3` (writes start-up values to RAM; does not load graphics) |
| 28 | Copied to `$7E:0064` |

**Making a new spawn point from a save state:** almost every field is a copy of RAM, so a save state taken with X
standing where he should spawn yields a record. [`scripts/state2spawn.py`](../scripts/state2spawn.py) does this
for RetroArch bsnes states, setting y to the camera top. Reproduced an original record byte-for-byte except y.

**Adding records:** move the stage's list to free space with the new record offsets added, and repoint
`$86:A780 + 2 × stage`. Mind the boss door rule below when choosing the index.

---

## 5. Boss doors and the camera-pan softlock

- The boss door object (`$87:F7A4`) compares `$1F81` with its entry in the per-door limit table **`$86:E452`**,
  indexed by the door's ID (the object's D+`$0B`). Flame Mammoth's door is ID `$06` with limit 5.
- **Checkpoint below the limit:** the door plays the boss intro (waits for free object slots, pans using `$86:E41A`).
- **At or above the limit:** the door assumes the boss is already beaten and sets only the left scroll target
  (`$1E5E`). The right target stays stale, the limits invert, and the camera pans and pushes X off screen.
- **So:** a spawn point added before a boss must use a checkpoint index **below** that door's limit. Appending new
  records after the originals fails for any door whose limit is lower than the new index. Replacing an
  earlier, unused index works.

---

## 6. Sigma stage 1: the Vile scene

- `$83:E933` ends the Vile/Zero scene: sets `$1F7D` = `$01` and `$1F81` = 1.
- `$83:E8F9` skips the scene setup when `$1F7D` = `$01`.
- Vile's object (`$88:D364`) goes straight to his fight state when `$1F7D` ≠ 0.
- Setting `$1F7D` = `$01` before loading stage `$09` starts the Vile fight with no scene.

---

## 7. How-to recipes (as done in this hack)

| Goal | How |
|---|---|
| New game starts at stage select (skip intro stage), keeping the title and options | Set `$1F9B` ≠ 0 during new-game setup (hook `$80:951C`); the game's own branch at `$80:9562` does the rest |
| Give all items | Write a full progress block to `$1F70`–`$1F9F`; clear the weapon slot of the stage being entered so its boss appears |
| Avoid the "fortress appears" cutscene after a boss when 8 weapons are owned | Set `$1F7C` bit 6 |
| Start a stage at a given checkpoint | Replace the `STZ $1F81` at `$80:995D` with a store of the wanted index |
| Return straight to stage select after a boss | Make `$80:9BD8` and `$80:9BEE` unconditional (`$80` = `BRA`) |
| Allow Exit on any stage | `$80:C93C`: `LDA #$40 / RTS` |
| Accept A on stage select | Hook the confirm check at `$80:BE39` |
| Change what a stage-select square does | Repoint its word in `$80:BFDE` (handler in bank `$80`) |
| Add text to the title screen | Repoint `$86:912B` to copies of the menu strings with an extra record (§3.3) |
| Draw extra graphics on stage select | Hook `$80:BDF1` (screen still blanked); upload to sprite VRAM, use sprite palettes 5–7 and OAM slots 96+ |

---

## 8. Pitfalls

- **HDMA truncates DMA.** The game runs HDMA on channel 7 on stage select; a general DMA on channel 7 (or while
  HDMA is active) got cut short. Use channel 0, set every DMA register for each transfer, and turn off NMI
  (`$4200` = 0) and HDMA (`$420C` = 0) during a bulk upload. Restore `$4200` from `$00C2`; the NMI restores HDMA from `$00C3`.
- **Asar branch syntax:** `BEQ $BE4A` with a literal address assembled as a raw offset byte in an `org`'d patch.
  Branch to a label instead.
- **Sprites are hidden during the stage-select unfold** (`$1E49` = `$02`), so sprite overlays appear only once it
  finishes. Clear the underlying BG tiles if the original art shouldn't show through first.
- **Headless emulation differs from real play** for some scripted events: the Vile fight didn't trigger in
  scripted Mesen runs but works in real play.

---

## 9. Related: Myriachan's practice ROM (Japanese v1.0 based)

`RockmanX1_Practice_2_20.smc` (speedrun.com resources), SHA-1 `83e40dd5638d0e6adf1ad0d1412839364c79c077`, is built
on **Rockman X (Japan) v1.0**; its code addresses don't match US v1.1. It copies 48-byte progress snapshots
(43 of them, at JP `$AF:EAFC`) into `$7E:1F70`–`$1F9F` on stage entry, which is how this block's layout was first
identified. Details in [`notes/practice-rom.md`](../notes/practice-rom.md).

## 10. Sources in this repo

- [`src/main.asm`](../src/main.asm) — every hook, with the original bytes in comments.
- [`notes/ram-map.md`](../notes/ram-map.md) — the chronological lab notebook these findings came from, including dead ends.
- [`notes/datacrystal/`](../notes/datacrystal/) — the same findings formatted for the Data Crystal wiki
  ([RAM map](https://datacrystal.tcrf.net/wiki/Mega_Man_X/RAM_map), [ROM map](https://datacrystal.tcrf.net/wiki/Mega_Man_X/ROM_map)).
- [`tests/`](../tests/) — headless Mesen 2 Lua tests that check these behaviours.

Other references: [TASVideos Mega Man X RAM map](https://tasvideos.org/GameResources/SNES/MegamanX/RAMMap).
