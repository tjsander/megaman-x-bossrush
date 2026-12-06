# Myriachan's practice ROM (RockmanX1_Practice_2_20.smc) — findings

Base: Japanese Rockman X v1.0 (header region 0, ver 0), headerless LoROM 1.5 MiB, dated 2017-12-15.
SHA-1 83e40dd5638d0e6adf1ad0d1412839364c79c077. Addresses below are JP; code addresses do NOT match US v1.1.
WRAM addresses are probably the same in US, but verify each one in Mesen before use.

## Where the added code lives
| Region | What |
|---|---|
| $86:FA60-$86:FCAB | Options menu text: KEY CONFIG, SOUND MODE, SOUND TEST, ROUTE (CATEGORY ANY%/100%, route variants, ICE/WATER), MISC. (OUTPUT, MUSIC, MIDPOINT, KEEP RNG, GODMODE, FIX DROP) |
| $86:FCAC-$86:FF2F | Options menu logic; hooked from title menu at $80:EA5C, $80:EAB8, $80:EAC7, $80:EB03 |
| $84:EE00-$84:F310 | Settings save/verify in SRAM, gameplay hooks (music, RNG, drops, godmode) |
| $80:BFF0-$80:C05E | Route snapshot loader (called from stage-load code in banks $90/$91/$9E/$A7/$A8) |
| $AF:EA00-$AF:F2EC | Route tables + 43 progress snapshots (48 bytes each at $AF:EAFC) |

Settings in SRAM $70:011B-$70:0121 (signature "CFG3" at $70:0100). $70:011B = category, $70:011C = route.

## How it sets up state
On stage entry it picks a snapshot by (category*5 + route) -> table $AF:EA00 -> stage index;
holding SELECT ($00A8 & $20) picks the "revisit" variant ("HOLD SELECT FOR REVISITS").
It copies 48 bytes into WRAM $7E:1F70-$7E:1F9F. That block is the whole progress state.

## Progress block $7E:1F70-$1F9F (inferred from snapshots, unverified)
| Address | Meaning (inferred) | Values seen |
|---|---|---|
| $1F7A | current stage id | 01-08 Mavericks, 09-0C Sigma 1-4 |
| $1F7B | fortress sub-stage | 00-03 |
| $1F7C-$1F7D | fortress progress flags | 40, C0 / 03 |
| $1F80 | lives | 02-03 |
| $1F83-$1F86 | sub-tanks, $80 = owned, low bits = energy | 8E = owned and full |
| $1F88-$1F96 (even) | 8 special weapons, $80 = owned, low bits = ammo | DC = owned and full |
| $1F98 | always DC: buster or a ninth weapon slot | DC |
| $1F99 | upgrades bitfield (armor parts and more) | 08 ... FF |
| $1F9A | max HP | 10 (none) to 20 (8 hearts) |
| $1F9C | heart tanks bitfield, 1 bit per heart | 00 ... FF |

First-visit snapshots leave that stage's own weapon unowned, so "boss beaten" appears to be the weapon-owned bit.
Snapshot $15/$16 (100%, at Sigma) = everything: all weapons, 4 full tanks, 8 hearts, $1F99 = FF.
