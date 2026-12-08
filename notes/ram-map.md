# Lab notebook: RAM map and routines — US Mega Man X v1.1

This is the chronological working log, including dead ends and superseded guesses. For the clean, current reference see [`docs/MEGA_MAN_X_US_V1.1_TECHNICAL_REFERENCE.md`](../docs/MEGA_MAN_X_US_V1.1_TECHNICAL_REFERENCE.md).

"Verified" = confirmed in this ROM by code reading and/or a live Mesen run. "Inferred" = from practice-ROM snapshots only.

## Progress block $7E:1F70-$7E:1F9F (48 bytes)
Same layout as JP v1.0: every byte in the block is referenced nearly the same number of times in both ROMs
(e.g. $1F7A 127 vs 126, $1F99 39 vs 39, $1F9A 19 vs 19).

| Address | Meaning | Status | Evidence |
|---|---|---|---|
| $1F7A | current stage: 00 intro, 01-08 Mavericks, 09-0C fortress 1-4 | verified | 00 on Start Game; boss-defeat code at $84:AA10 branches on < 09 |
| $1F7B | fortress sub-stage | inferred | |
| $1F7C-$1F7D | fortress progress flags | inferred | |
| $1F7E | progress flags, saved in password | verified (in password) | password encoder $80:F0AD |
| $1F80 | lives | verified | 02 on Start Game |
| $1F82 | set to 01 at new game | verified (value only) | |
| $1F83-$1F86 | sub-tanks: $80 owned, low bits energy | inferred | snapshots use 8E |
| $1F88-$1F96 (even) | weapon slot for stage 1-8: bit $40 = boss beaten / weapon owned, low bits = ammo | verified | $84:AA10 sets bit $40 at $1F88+2*(stage-1); $80:C126 and $80:F09E read bit $40 |
| $1F98 | set to DC at new game; buster or similar | verified (value only) | |
| $1F99 | upgrades bitfield (armor parts etc.) | verified (in password) | $80:F090 |
| $1F9A | max HP: 10 base, +2 per heart, 20 max | verified (value only) | 10 on Start Game |
| $1F9C | heart tanks bitfield | verified (in password) | $80:F095 |

## Key code (US addresses)
| Address | What |
|---|---|
| $84:AA10 | boss defeated: set bit $40 in that stage's weapon slot |
| $80:C126 | builds a bitmask of beaten bosses from the slots |
| $80:F090 | password encoder: reads $1F99, $1F9C, slot bit $40, $1F7E |

## Loadout plan
Write the "everything" snapshot (practice ROM snapshot $15), then write $00 to the slot of the stage being entered,
so that stage's boss still spawns.

## Game state machine
| Address | Meaning | Status |
|---|---|---|
| $D1 | top mode: 00 title/attract, 02 game | verified (live) |
| $D2 | game sub-mode (table $80:9544): 00 new game / stage select, 02 stage load+play, 04 ... | verified (live) |
| $D3, $D4 | sub-steps of $D2 | verified (live) |
| $1E48-$1E5F | stage-select work area (D = $1E48): $1E49 state (00 init, 02 fade-in, 04 input, 06 picked), $1E4C/$1E4F cursor x/y | verified (live) |
| $1F81 | current checkpoint index | verified (code + live) |
| $1F9B | 0 = new game goes to intro stage; nonzero = goes to stage select | verified (live) |
| $0BAD | X's x-position (word) | verified (live) |
| $1F7A | also used as boot/title state (10, 23, 24) before a game starts | verified (live) |

Stage select confirms with B or Y (the joypad high byte at $00AC, bits $80/$40).

## Hook sites (US v1.1)
| Hook | Address | Original bytes | Plan |
|---|---|---|---|
| Start Game | $80:951C, inside new-game init $80:94E7 | A9 40 8D 98 1F (LDA #$40 / STA $1F98) | JSL loadout: full progress block + $1F9B = 04. Then the branch at $80:9562 goes to stage select instead of the intro (verified live by poking $1F9B) |
| Stage picked | $80:C043 | 8D 7A 1F E6 01 E6 01 (STA $1F7A / INC $01 / INC $01) | JSL: store stage, refill loadout, zero the entered stage's weapon slot, advance $1E49 by 2 |
| Stage start checkpoint | $80:995D | 9C 81 1F AD 7F 1F (STZ $1F81 / LDA $1F7F) | JSL: $1F81 = last checkpoint for $1F7A, then LDA $1F7F (verified live: X spawns at the cp2 record) |

Stage-select cell -> stage id: code at $80:C023-$80:C041 (each cell loads a constant 01-08, then STA $1F7A).

## Checkpoints (table $86:A780: relative word pointers per stage -> 29-byte spawn records)
| Stage | Count | Last-record x, y |
|---|---|---|
| 01-08 Mavericks | 3 each (start, mid, near end) | st01 cp2 x=$1C80 y=$0200; st02 cp2 x=$1E80 y=$0100 |
| 09 fortress 1 | 5 | |
| 0A fortress 2 | 4 | |
| 0B fortress 3 | 6 | |
| 0C fortress 4 | 1 | the final stage has only its start point: Velguarder/Sigma/Wolf Sigma need custom records |
Spawn record: bytes 3-4 x, 5-6 y, 7-8 camera x (others not decoded yet).

Open: is cp2 really the boss corridor? Needs a visual check. What sets $1F7F (forces checkpoint 3 at $80:9965)?
What does the $80:95B6 check do (sends D3 to $16)?

## Stage exit (verified live)
Boss defeat: $84:AA10 sets the weapon bit, $84:AA32 INC $1F23. The stage handler ($80:9AE5) goes to $D3=08, then
$D3=0A once $1F23 bit 7 is set, shows the password screen, and at $80:9BF3 checks whether all 8 bosses are beaten.
If they are, and $1F7C bit $40 is clear, it sets stage $09, TSB $1F7C #$40 and plays the fortress cinematic ($80:9C07).
The loadout sets $1F7C = $40 so it always returns to stage select. $1F23 = $80 simulates "boss beaten" in tests.

## Joypad (verified live)
$00A7 held low byte (A $80, X $40, L $20, R $10), $00A8 held high byte (B $80, Y $40, Select $20, Start $10, d-pad),
$00AB / $00AC newly pressed, same layout. The stage-select screen never reads A, X, L or R.

## Stage select corners (patched)
Confirm dispatch table $80:BFDE (one word per cell, index y*4+x). Corners now point at bank-$80 stubs ($80:FC00) that load
stage 09-0C and jump to $80:C043. Original: UL/UR/LL switched the info display ($1E4B), LR entered the fortress.
Free space: $80:FBCD-$80:FFA3 (all $FF). $7E:FF90 = spawn point chosen on stage select (no game code touches $7E:FF87-FF9E).

## Fortress spawn points (screenshots via emu.takeScreenshot, see tests/shoot_spawns.py)
| Stage | Spawns | What's there |
|---|---|---|
| 09 | 0 start (rooftops), 1 Vile fight (user-confirmed; headless the scene plays without the fight), 2 interior, needs a climb, 3 outdoor section start, 4 corridor -> Bospider | |
| 0A | 0 start, 1 interior, 2 sky platform, 3 corridor -> Rangda Bangda | |
| 0B | 0-4 pipe sections, 5 corridor -> D-Rex | |
| 0C | 0 the chasm/shaft leading to the final bosses (user-confirmed as the right start) | |
Fortress boss defeat with $1F7C bit $40 set returns to stage select (simulated, ~270 frames).

## Pause menu Exit (patched)
$80:C93C decides whether Exit is allowed (caller $80:C706 tests for zero). Original: only stages 01-08 with the boss
beaten. Patched to LDA #$40 / RTS, so it's always allowed; Exit from any stage returns to stage select (tests/test_exit.lua).
Pause-menu cursor = D+$0A with D = $1EC8: left column 0-4, right column 5-9, Escape = 9.

## Fortress 1 order (from the user): Vile -> Boomer Kuwanger rematch -> Bospider.
Spawn 2 leads to a ladder climb; spawn 3 is a single locked desert screen (X can't leave it, nothing appears in 5000 frames).

User confirmed in RetroArch (bsnes): all four corners start where wanted (Vile, Rangda Bangda, D-Rex, final-boss chasm).

## Rematches (A on a portrait)
Stage ids = weapon slot order: 01 Launch Octopus, 02 Sting Chameleon, 03 Armored Armadillo, 04 Flame Mammoth,
05 Storm Eagle, 06 Spark Mandrill, 07 Boomer Kuwanger, 08 Chill Penguin (pause menu skips the entered stage's slot).
Tables RematchStage / RematchCheckpoint in src/main.asm. Mapped: 07 Kuwanger -> fortress 1 spawn 2 (L held: spawn 3).
Fortress 1 spawn 3 (desert screen): nothing appears even with no input for 1500 frames.
$84:AADD only stops a Maverick reappearing in his own stage (stages < 09); it doesn't affect the fortress.

## Custom spawn points (scripts/state2spawn.py)
Workflow: user saves a RetroArch (bsnes) state standing where X should start; state2spawn.py decodes it (rzip ok)
and prints a 29-byte record. Record y must be the camera top ($00B6), not X's standing y: X beams in from y and
drops to the floor, and a beam that starts inside a platform falls through it (X died in a pit on the first try).
New records go in free space; the stage's list is moved there with the record appended and $86:A780+2*stage repointed.
Fortress 1 spawn 5 = Boomer Kuwanger's door (verified headless: X walks in, Kuwanger fight starts).

## Fortress 2 custom spawns
4 = Chill Penguin's first door (slot 0), 5 = Storm Eagle's sky walkway (slot 1). Eagle verified headless (fight starts).
Penguin headless: X walks through both doors, the boss bar appears, X is frozen and Penguin never shows (X takes
1 damage from something unseen). Not fixed by: byte 28 = 0C, byte 2 = 00 (changes the room palette), byte 0 = 00.
Original spawn 1 (x=0780, ev 03) is inside Penguin's arena with open scroll limits: the post-Penguin respawn.
The original game has no spawn between the stage start and Penguin. Waiting on a real-play test (headless also
missed the Vile fight that works for the user).
$81:80E3 (record byte 27) writes start-up values to RAM; it doesn't load graphics.
Slots 2 and 3 (first sent as Armadillo) are fortress 2 at x=129B and x=137C, just before Rangda Bangda. The user confirmed this; they are not Armadillo. Not needed: the upper-right corner already starts there.

### Fortress 1: Vile intro flag (confirmed in code)
- `$1F7D` = 01 in fortress 1 means the Vile/Zero intro scene has played. `$83:E933` sets it, together with `$1F81` = 1, once the scene ends.
- Vile's object (`$88:D364`) skips straight to its fight state when `$1F7D` is nonzero. `$83:E8F9` skips the scene setup when it is 01.
- The user's save state 4, taken at the door after triggering the fight and dying, matches the corner start in RAM except for lives and `$1F25` (a fade value). That state's spawn record is byte-for-byte the original spawn 1.
- The patch now sets `$1F7D` = 01 for fortress 1 (`FortressFlags7D`). In headless runs the scene no longer plays. Vile's appearance is waiting on the user's check in RetroArch.

### Boss doors check the checkpoint number (confirmed in code and headless)
- The boss door object (`$87:F7A4`) reads `$1F81` and compares it with its entry in `$86:E452` (indexed by the door's id at D+`$0B`).
- Below the entry, the door runs the boss intro: it waits for free object slots, then pans using `$86:E41A`.
- At or above the entry, it only sets the left scroll target (`$1E5E`). The right target stays stale, so the limits invert and the camera pan pushes X out.
- So a custom spawn must sit at an index below that boss door's entry. Appending it past the original records doesn't work. Mammoth's door (id 06) has an entry of 5.
- Fix: Penguin's door spawn replaces fortress 2 index 0, and the stage start moves to index 4. Mammoth's door spawn replaces fortress 3 index 4.
- The scroll limits `$1E56`-`$1E5C` ease toward targets at `$1E5E`/`$1E60` (x) each frame (`$80:E1F5`, `$80:E235`).

### Post-stage screens skipped (confirmed headless)
- The stage-exit handler at `$80:9BAD` calls the weapon-get screen (`JSR $AB9A`, skipped by the game when `$1FA0` is set after Exit) and then the password screen (`JSR $EFBE`, skipped by the game when `$1F7B` = 4).
- The patch makes both branches unconditional (`$80:9BD8` and `$80:9BEE` → `BRA`), so neither routine runs or draws anything.
- Return to stage select now takes 170 frames instead of about 420, with no button press. The test fails if either routine ever executes.
- A on the upper-left corner starts fortress 1 at original spawn 4, Bospider's door. The L/R/X scouting aid is removed.

### Stage-select corner art (confirmed headless)
- The stage-select screen uses BG mode 1. BG1 holds the portraits and panels, and all 8 of its palettes are in use. BG2 holds Sigma's face, BG3 the frame. Sprite palettes 0, 2, 5, 6 and 7 are free there.
- Its setup ends at `$80:BDF1` (`LDA #$0F / STA $00B3`, the fade-in brightness) while the screen is still blanked. The NMI copies `$B3` to `$2100` every frame (`$80:8421`), writes HDMA enable from `$C3` (`$80:840C`), and sends the OAM buffer `$0700` (544 bytes) every frame. It sends the palette buffer `$0300` when `$A1` ≠ 0. `$C2` is the `$4200` shadow.
- The hook uploads 18 rows of 6 tiles to sprite VRAM word `$7000`+ (tiles 256–447). Each copy sets every DMA register again on channel 0, with NMI and HDMA off: HDMA cuts a running DMA short, and the NMI reuses the registers. It then writes palettes 5–7 into `$0300`+`$1A0` and 27 large sprites into OAM buffer slots 96–122, which the game never touches on this screen. `StagePicked` moves them off screen.
- The game turns sprites off (main-screen layers without OBJ) during the screen's opening unfold effect (`$1E49` = 02), so the hook also clears the inner 4×4 of each original panel in the BG1 tilemap (BG1 tile 0, palette 6). Otherwise the old STAGE/MAP/SPEC panels show until the art appears.

### Title screen text (confirmed headless)
- The title menu is BG3 text in the game's 8×8 font, which is loaded with ASCII codes as tile numbers (uppercase, digits, punctuation).
- It's drawn from text-id strings. Pointers at `$86:912B` (three entries) lead to `$86:9349`, `$9375` and `$93A1`, one per highlighted item. Each record is: length, tilemap attribute, BG3 tilemap word address (BG3 map at word `$0800`), then the characters. `$00` ends the string.
- Attributes: `$20` = priority with palette 0 (cyan), `$24` = palette 1 (orange, the highlighted item), `$2C` = palette 3 (gold).
- The patch repoints the three entries to copies with a "BOSS RUSH" record at row 16, columns 11–19, in gold.
