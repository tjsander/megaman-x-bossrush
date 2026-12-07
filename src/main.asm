; Mega Man X (US v1.1) boss-practice patch
; Assemble with Asar 1.91 onto a clean copy of the US v1.1 ROM (see build.py).
lorom

; New code goes in the free space at the end of bank $86 ($86:FA44-$86:FFFF is $FF in the clean ROM).
!FREE = $86FB00
!ChosenCheckpoint = $7EFF90         ; unused by the game (no references to $7E:FF87-$FF9E)

;------------------------------------------------------------------------------
; Hook 1: Start Game. Inside new-game init, after the weapon slots are cleared.
; Original: $80:951C  A9 40 8D 98 1F  (LDA #$40 / STA $1F98)
org $80951C
    JSL NewGame
    NOP

;------------------------------------------------------------------------------
; Hook 2: stage picked on stage select. A = stage id (01-08), D = $1E48.
; Original: $80:C043  8D 7A 1F E6 01 E6 01  (STA $1F7A / INC $01 / INC $01)
org $80C043
    JSL StagePicked
    NOP #3

;------------------------------------------------------------------------------
; Hook 3: checkpoint reset at stage start.
; Original: $80:995D  9C 81 1F AD 7F 1F  (STZ $1F81 / LDA $1F7F); the next BEQ tests $1F7F.
org $80995D
    JSL StageStartCheckpoint
    NOP #2

;------------------------------------------------------------------------------
; Hook 4: stage-select confirm also accepts A (A = fortress rematch of that portrait).
; Original: $80:BE39  AD AC 00 29 40 D0 07 AD AC 00 29 80 F0 03  (B or Y newly pressed -> JSR $BFD2)
org $80BE39
    JSL ConfirmPressed
    BEQ ConfirmSkip                 ; must be a label: Asar reads "BEQ $BE4A" as a raw offset byte
    NOP #8
org $80BE4A
ConfirmSkip:

;------------------------------------------------------------------------------
; Hook 5: corner squares. The confirm dispatch table at $80:BFDE has one entry per cursor cell
; (index = y*4 + x). Corners originally switched the info display (UL/UR/LL) or entered the fortress (LR).
org $80BFDE            ; cell 0 (upper left)
    dw CornerUL
org $80BFE4            ; cell 3 (upper right)
    dw CornerUR
org $80BFF6            ; cell 12 (lower left)
    dw CornerLL
org $80BFFC            ; cell 15 (lower right)
    dw CornerLR

; Corner handlers must live in bank $80 (JMP ($BFDE,X) stays in the bank). Free space: $80:FBCD-$80:FFA3.
org $80FC00
CornerUL:                           ; fortress 1: Vile, then Bospider
    LDA #$09
    JMP $C043
CornerUR:                           ; fortress 2: Rangda Bangda
    LDA #$0A
    JMP $C043
CornerLL:                           ; fortress 3: D-Rex
    LDA #$0B
    JMP $C043
CornerLR:                           ; fortress 4: final battle
    LDA #$0C
    JMP $C043
assert pc() <= $80FFA4

;------------------------------------------------------------------------------
; Hook 6: Exit in the pause menu is always allowed. $80:C93C (called from $80:C706, which only tests
; for zero) originally allowed Exit only on stages 01-08 whose boss is beaten, else buzzed and returned 0.
org $80C93C
    LDA #$40
    RTS

; Hook 8: corner art on stage select. At the end of the stage-select setup (still blanked, just before the
; fade-in), load the corner art (art/corners.png, converted by build.py) into sprite VRAM and sprite palettes 5-7, and place
; 27 large sprites over the three corner panels. The game never touches OAM buffer slots 96+ on this screen.
; Original: $80:BDF1  A9 0F 8D B3 00  (LDA #$0F / STA $00B3: brightness target for the fade-in)
org $80BDF1
    JSL CornerArtInit
    NOP

; Hook 7: after a stage ends, skip the weapon-get screen and the password screen and go straight back to
; stage select. Both are self-contained subroutines in the stage-exit handler ($80:9BAD); the game
; already skips the first after Exit ($1FA0 set) and the second in the final stage ($1F7B = 4).
; The branches are made unconditional, so neither screen is drawn at all.
org $809BD8
    db $80                          ; was BNE: always skip JSR $AB9A (weapon-get screen)
org $809BEE
    db $80                          ; was BEQ: always skip JSR $EFBE (password screen)

;------------------------------------------------------------------------------
; Extra spawn points. $86:A780 holds a word per stage: offset (from $A780) of that stage's list of record
; offsets. A stage that gets new spawns has its list moved to free space with the new records appended.
org $86A792                         ; $86:A780 + 2 * stage $09
    dw (Stage09List&$FFFF)-$A780
org $86A794                         ; $86:A780 + 2 * stage $0A
    dw (Stage0AList&$FFFF)-$A780
org $86A796                         ; $86:A780 + 2 * stage $0B
    dw (Stage0BList&$FFFF)-$A780

;------------------------------------------------------------------------------
org !FREE

; Full loadout written to $7E:1F7B-$7E:1F9F ($1F7A, the stage byte, is left alone).
; Layout: notes/ram-map.md. Values follow the practice ROM's "everything" snapshot.
LoadoutTable:
    db $00                          ; 1F7B fortress sub-stage
    db $C0                          ; 1F7C bit $40: fortress-opening cinematic seen (else beating the last
                                    ;   unbeaten boss plays it, $80:9C07); bit $80: Zero's fortress intro seen
    db $00                          ; 1F7D fortress progress
    db $80                          ; 1F7E bit $80: Hadouken owned (set by the capsule at $87:D0DB; X checks it
                                    ;   at $81:A0FC, and it only fires at full HP). Low bits: capsule visit count
    db $00                          ; 1F7F
    db $02                          ; 1F80 lives
    db $00                          ; 1F81 checkpoint (set at stage start)
    db $01                          ; 1F82
    db $8E,$8E,$8E,$8E              ; 1F83-1F86 sub-tanks: owned, full
    db $00                          ; 1F87
    db $DC,$00,$DC,$00,$DC,$00,$DC,$00 ; 1F88-1F8F weapons 1-4: owned, full
    db $DC,$00,$DC,$00,$DC,$00,$DC,$00 ; 1F90-1F97 weapons 5-8: owned, full
    db $DC                          ; 1F98
    db $FF                          ; 1F99 upgrades: all
    db $20                          ; 1F9A max HP: 8 heart tanks
    db $04                          ; 1F9B nonzero: Start Game goes to stage select, not the intro
    db $FF                          ; 1F9C heart tanks: all
    db $00,$00,$00                  ; 1F9D-1F9F
LoadoutTableEnd:

; Checkpoint to start at, per stage id 00-0C.
; Fortress values are first guesses until each spawn point has been scouted.
CheckpointTable:
    db $00                          ; 00 intro
    db $02,$02,$02,$02,$02,$02,$02,$02 ; 01-08 Mavericks: third spawn point (boss corridor)
    db $01                          ; 09 fortress 1: spawn 1 = Vile fight (confirmed by user in RetroArch)
    db $03                          ; 0A fortress 2: spawn 3 = corridor before Rangda Bangda (confirmed by user)
    db $05                          ; 0B fortress 3: spawn 5 = corridor before D-Rex (confirmed by user)
    db $00                          ; 0C fortress 4: only spawn = the chasm leading to the final bosses (confirmed by user)
CheckpointTableEnd:

; Fortress progress bytes per fortress stage 09-0C ($1F7B sub-stage, $1F7D), as in the practice ROM's snapshots.
FortressSubStage:
    db $00,$01,$02,$03
FortressFlags7D:
    db $01,$03,$03,$03         ; fortress 1: 01 = Vile intro scene already seen (set by $83:E933), so his fight starts at once

; A on a Maverick portrait: that boss's fortress rematch. Stage id and spawn point per Maverick 01-08
; (01 Launch Octopus, 02 Sting Chameleon, 03 Armored Armadillo, 04 Flame Mammoth, 05 Storm Eagle,
;  06 Spark Mandrill, 07 Boomer Kuwanger, 08 Chill Penguin). $FF = not mapped yet (A behaves like B).
RematchStage:                       ; locations from the user
    db $0B                          ; 01 Launch Octopus    fortress 3
    db $0B                          ; 02 Sting Chameleon   fortress 3
    db $0B                          ; 03 Armored Armadillo fortress 3
    db $0B                          ; 04 Flame Mammoth     fortress 3
    db $0A                          ; 05 Storm Eagle       fortress 2
    db $0B                          ; 06 Spark Mandrill    fortress 3
    db $09                          ; 07 Boomer Kuwanger   fortress 1
    db $0A                          ; 08 Chill Penguin     fortress 2
RematchCheckpoint:                  ; 0 = stage start until a door spawn is made from a save state
    db $03                          ; 01 Launch Octopus: original spawn 3, his door (user save state 7 is a few pixels from it)
    db $01                          ; 02 Sting Chameleon: original spawn 1, his door (user save state 5 matches it)
    db $00                          ; 03 Armored Armadillo: fortress 3 start is right outside his door (user, RetroArch)
    db $04                          ; 04 Flame Mammoth: custom spawn in slot 4, his door (user save state 8)
    db $05                          ; 05 Storm Eagle: custom spawn 5, sky walkway
    db $02                          ; 06 Spark Mandrill: original spawn 2, his door (user save state 6 matches it)
    db $05                          ; 07 Boomer Kuwanger: custom spawn 5, the corridor at his door
    db $00                          ; 08 Chill Penguin: custom spawn in slot 0, his door (user save state 0)

; Fortress 1 spawn list: the original five records ($86:AB1E-$AB92), then new ones.
Stage09List:
    dw $AB1E-$A780,$AB3B-$A780,$AB58-$A780,$AB75-$A780,$AB92-$A780
    dw (Spawn09_Kuwanger&$FFFF)-$A780   ; 5
; Built by scripts/state2spawn.py from a RetroArch state the user saved at Boomer Kuwanger's door.
Spawn09_Kuwanger:
    db $06,$00,$03,$98,$0F,$00,$01,$00,$0F,$00,$01,$80,$07,$00,$05,$00,$0F,$00,$0F,$00,$01,$00,$01,$00,$00,$80,$04,$00,$08

; Fortress 2 spawn list: the original four records, then new ones.
Stage0AList:
; Index 0 is replaced for Chill Penguin: his door needs $1F81 below its $86:E452 entry, and the only
; original checkpoint before him is 0. The stage start moves to index 4.
    dw (Spawn0A_Penguin&$FFFF)-$A780,$ABCC-$A780,$ABE9-$A780,$AC06-$A780
    dw $ABAF-$A780                      ; 4 (old index 0, stage start)
    dw (Spawn0A_Eagle&$FFFF)-$A780      ; 5
; From the user's RetroArch states (slot 0: Chill Penguin's door, slot 1: Storm Eagle's walkway).
Spawn0A_Penguin:                    ; slot 0: at his door
    db $01,$00,$01,$B4,$05,$00,$05,$00,$05,$00,$05,$80,$02,$80,$05,$C0,$04,$00,$05,$00,$05,$00,$05,$00,$00,$00,$03,$00,$08
Spawn0A_Eagle:
    db $05,$00,$01,$39,$10,$00,$02,$B9,$0F,$00,$02,$DC,$07,$00,$04,$00,$0D,$00,$12,$00,$02,$00,$02,$00,$00,$00,$03,$00,$0C

; Fortress 3 spawn list: the original six records ($86:AC23-$ACB4), then new ones.
Stage0BList:
; Index 4 is replaced: a boss door ($87:F7A4) plays the boss intro only while $1F81 is below its entry in
; $86:E452 (5 for Mammoth's door). A spawn appended past the originals sets a higher $1F81, so the door
; skips the intro and leaves the scroll limits inverted (the camera pan that pushes X out).
    dw $AC23-$A780,$AC40-$A780,$AC5D-$A780,$AC7A-$A780
    dw (Spawn0B_Mammoth&$FFFF)-$A780    ; 4 (was $AC97, which nothing here uses)
    dw $ACB4-$A780
    dw $AC97-$A780                      ; 6 (old index 4, kept so the count is unchanged)
; From the user's RetroArch state (slot 8: outside Flame Mammoth's door).
Spawn0B_Mammoth:
    db $08,$00,$00,$B4,$0D,$00,$02,$00,$0D,$00,$02,$00,$0D,$00,$02,$00,$0A,$00,$0D,$00,$02,$00,$02,$00,$00,$00,$00,$0E,$08

;------------------------------------------------------------------------------
; Corner art (hook 8). Layout and format: README.md, "Corner art".
!CornerVram = $7000                 ; word address of sprite tile 256 (OBJ base $6000 + name-table offset $1000)
!CornerOamSlot = 96
!CornerSprites = 27
!CornerBlankTile = $1800             ; BG1 tile 0 (empty), palette 6, as the panel frame uses

CornerArtInit:                      ; 8-bit A on entry; D = $1E48
    PHP
    SEP #$20
    REP #$10
    LDA #$00
    STA $4200                       ; NMI off during the upload: its own VRAM/DMA work would interleave with ours
    STA $420C                       ; HDMA off too (it cuts a running DMA short); the NMI restores it from $C3
    LDA #$80
    STA.l $7E00B3                   ; forced blank, kept by the NMI afterwards until the fade-in ($B3 -> $2100)
    STA $2100
    STA $2115                       ; VRAM increment after high byte
    LDX #$0000
-   SEP #$20                        ; channel 0 (the NMI's channel; the NMI is off here)
    LDA #$01
    STA $4300                       ; DMA 0: CPU -> PPU, two registers ($2118/$2119)
    LDA #$18
    STA $4301
    LDA.b #CornerTiles>>16
    STA $4304
    REP #$20
    LDA.l CornerRowSource,x         ; 18 rows of 6 tiles: copy each to its place in the 16-tile-wide sheet
    STA $4302
    LDA.l CornerRowVram,x
    STA $2116
    LDA.w #6*32
    STA $4305
    SEP #$20
    LDA #$01
    STA $420B
    REP #$20
    INX #2
    CPX.w #18*2
    BNE -
    LDX #$0000                      ; clear the inside of the three original panels in the BG1 tilemap:
-   LDA.l CornerPanelRows,x         ; sprites are off during the screen's opening effect, which would
    STA $2116                       ; otherwise show the old STAGE/MAP/SPEC panels before the art appears
    LDY.w #4
--  LDA.w #!CornerBlankTile
    STA $2118
    DEY
    BNE --
    INX #2
    CPX.w #12*2
    BNE -
    SEP #$20
    LDA.l $7E00C2                   ; restore NMI/joypad enable from the game's shadow
    STA $4200
    LDX.w #CornerPalettesEnd-CornerPalettes-1
-   LDA.l CornerPalettes,x
    STA.l $7E0300+$1A0,x            ; palette buffer, sprite palettes 5-7 (CGRAM 208-255)
    DEX
    BPL -
    LDA #$01
    STA.l $7E00A1                   ; upload the palette buffer at the next NMI
    LDX.w #!CornerSprites*4-1
-   LDA.l CornerOam,x
    STA.l $7E0700+(!CornerOamSlot*4),x
    DEX
    BPL -
    LDX #$0006
-   LDA.l CornerOamHigh,x
    STA.l $7E0900+(!CornerOamSlot/4),x
    DEX
    BPL -
    PLP
    LDA #$0F                        ; original
    STA.l $7E00B3
    RTL

CornerArtHide:                      ; move the corner sprites off screen (on leaving stage select)
    PHP
    SEP #$20
    REP #$10
    LDX.w #(!CornerSprites-1)*4
    LDA #$E0
-   STA.l $7E0700+(!CornerOamSlot*4)+1,x
    DEX #4
    BPL -
    PLP
    RTS

CornerOam:                          ; x, y, tile, attr (name table 2, palette 5/6/7, priority 3)
    db $20,$0F,$00,$3B
    db $30,$0F,$02,$3B
    db $40,$0F,$04,$3B
    db $20,$1F,$20,$3B
    db $30,$1F,$22,$3B
    db $40,$1F,$24,$3B
    db $20,$2F,$40,$3B
    db $30,$2F,$42,$3B
    db $40,$2F,$44,$3B
    db $B0,$0F,$06,$3D
    db $C0,$0F,$08,$3D
    db $D0,$0F,$0A,$3D
    db $B0,$1F,$26,$3D
    db $C0,$1F,$28,$3D
    db $D0,$1F,$2A,$3D
    db $B0,$2F,$46,$3D
    db $C0,$2F,$48,$3D
    db $D0,$2F,$4A,$3D
    db $20,$9F,$60,$3F
    db $30,$9F,$62,$3F
    db $40,$9F,$64,$3F
    db $20,$AF,$80,$3F
    db $30,$AF,$82,$3F
    db $40,$AF,$84,$3F
    db $20,$BF,$A0,$3F
    db $30,$BF,$A2,$3F
    db $40,$BF,$A4,$3F
CornerRowVram:                      ; VRAM word address of each packed row: corner, then row 0-5
    dw !CornerVram+$000,!CornerVram+$100,!CornerVram+$200,!CornerVram+$300,!CornerVram+$400,!CornerVram+$500
    dw !CornerVram+$060,!CornerVram+$160,!CornerVram+$260,!CornerVram+$360,!CornerVram+$460,!CornerVram+$560
    dw !CornerVram+$600,!CornerVram+$700,!CornerVram+$800,!CornerVram+$900,!CornerVram+$A00,!CornerVram+$B00
CornerPanelRows:                    ; BG1 tilemap word address of each panel's inner 4x4 rows ($5000 + row*32 + col)
    dw $5000+(3*32)+5,$5000+(4*32)+5,$5000+(5*32)+5,$5000+(6*32)+5      ; upper left: cols 5-8, rows 3-6
    dw $5000+(3*32)+23,$5000+(4*32)+23,$5000+(5*32)+23,$5000+(6*32)+23  ; upper right: cols 23-26
    dw $5000+(21*32)+5,$5000+(22*32)+5,$5000+(23*32)+5,$5000+(24*32)+5  ; lower left: rows 21-24
CornerRowSource:                    ; source of each packed row
    dw CornerTiles+(0*192),CornerTiles+(1*192),CornerTiles+(2*192),CornerTiles+(3*192),CornerTiles+(4*192),CornerTiles+(5*192)
    dw CornerTiles+(6*192),CornerTiles+(7*192),CornerTiles+(8*192),CornerTiles+(9*192),CornerTiles+(10*192),CornerTiles+(11*192)
    dw CornerTiles+(12*192),CornerTiles+(13*192),CornerTiles+(14*192),CornerTiles+(15*192),CornerTiles+(16*192),CornerTiles+(17*192)
CornerOamHigh:                      ; size bits: slots 96-122 large
    db $AA,$AA,$AA,$AA,$AA,$AA,$2A
CornerPalettes:
    incbin "../out/corners.pal"
CornerPalettesEnd:

ApplyLoadout:                       ; 8-bit A/X/Y; clobbers A, X
    LDX.b #LoadoutTableEnd-LoadoutTable-1
-   LDA.l LoadoutTable,x
    STA.l $7E1F7B,x
    DEX
    BPL -
    RTS

NewGame:
    PHP
    SEP #$30
    JSR ApplyLoadout
    PLP
    RTL

; Stage-select confirm: Z clear if B or Y ($00AC bits $80/$40) or A ($00AB bit $80) was just pressed.
ConfirmPressed:
    LDA.l $7E00AC
    AND #$C0
    BNE +
    LDA.l $7E00AB
    AND #$80
+   RTL

; Stage picked. A = stage id: 01-08 portrait, 09-0C corner. D = $1E48 (stage-select work area).
StagePicked:
    PHP
    SEP #$30
    STA.l $7E1F7A
    JSR CornerArtHide
    JSR ApplyLoadout
    LDA.l $7E1F7A
    CMP #$09
    BCS .fortress
    TAX
    LDA.l $7E00A7                   ; A held: fortress rematch, if mapped
    BPL .maverick
    LDA.l RematchStage-1,x
    BMI .maverick
    STA.l $7E1F7A
    LDA.l RematchCheckpoint-1,x
    BRA .fortressAt
.maverick                           ; leave this stage's weapon unowned so its boss spawns
    TXA
    DEC
    ASL
    TAX
    LDA #$00
    STA.l $7E1F88,x
    LDA.l $7E1F7A
    TAX
    LDA.l CheckpointTable,x
    BRA .store
.fortress
    TAX
    LDA.l CheckpointTable,x
    CPX #$09                        ; upper-left corner with A held: Bospider's door (original spawn 4)
    BNE .fortressAt
    PHA
    LDA.l $7E00A7
    BPL +
    PLA
    LDA #$04
    BRA .fortressAt
+   PLA
.fortressAt                         ; A = spawn point, $1F7A = fortress stage 09-0C
    PHA
    LDA.l $7E1F7A
    SEC
    SBC #$09
    TAX
    LDA.l FortressSubStage,x
    STA.l $7E1F7B
    LDA.l FortressFlags7D,x
    STA.l $7E1F7D
    PLA
.store
    STA.l !ChosenCheckpoint
    PLP
    INC $01                         ; original: INC $01 / INC $01 (D = $1E48)
    INC $01
    RTL

; Stage start: use the spawn point chosen on stage select (replaces STZ $1F81).
StageStartCheckpoint:
    PHP
    SEP #$30
    LDA.l !ChosenCheckpoint
    STA.l $7E1F81
    PLP
    LDA $1F7F                       ; original instruction; sets Z for the BEQ that follows
    RTL

;-----------------------------------------------------------------------------
; Title screen: "BOSS RUSH" under the logo, in the menu's own font (BG3, ASCII tile numbers).
; The menu is drawn from text id strings at $86:9349/$9375/$93A1 (one per highlighted item, pointers at
; $86:912B). Each record: length, attribute, BG3 tilemap word address, characters; $00 ends the string.
; Copies of the three strings with one more record, repointed below.
!TitleTextAttr = $2C                    ; priority, BG3 palette 3 (gold)
!TitleTextVram = $0800+(16*32)+11       ; BG3 tilemap: row 16 (y = 128), columns 11-19, centred on the menu
macro TitleMenu(a, b, c)
    db $0B,<a>,$8A,$0A,"GAME  START"
    db $09,<b>,$CA,$0A,"PASS WORD"
    db $0B,<c>,$0A,$0B,"OPTION MODE"
    db $09,!TitleTextAttr : dw !TitleTextVram : db "BOSS RUSH"
    db $00
endmacro
TitleMenu0: %TitleMenu($24, $20, $20)
TitleMenu1: %TitleMenu($20, $24, $20)
TitleMenu2: %TitleMenu($20, $20, $24)

assert pc() <= $870000

;------------------------------------------------------------------------------
; Corner art tiles, converted by build.py from art/corners.png: 3 corners x 6 rows x 6 tiles (3456 bytes).
; Free space: $88:ECA7-$88:FFFF is $FF in the clean ROM.
org $88ED00
CornerTiles:
    incbin "../out/corners_packed.bin"
CornerTilesEnd:
assert pc() <= $890000

org $86912B                             ; text id pointers for the three title menu variants
    dw TitleMenu0, TitleMenu1, TitleMenu2
