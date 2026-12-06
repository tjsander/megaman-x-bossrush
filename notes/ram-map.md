# Verified RAM map — US Mega Man X v1.1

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
