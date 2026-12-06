; Mega Man X (US v1.1) boss-practice patch
; Assemble with Asar 1.91 onto a clean copy of the US v1.1 ROM (see build.py).
lorom

; New code goes in the free space at the end of bank $86 ($86:FA44-$86:FFFF is $FF in the clean ROM).
!FREE = $86FB00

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
org !FREE

; Full loadout written to $7E:1F7B-$7E:1F9F ($1F7A, the stage byte, is left alone).
; Layout: notes/ram-map.md. Values follow the practice ROM's "everything" snapshot.
LoadoutTable:
    db $00                          ; 1F7B fortress sub-stage
    db $40                          ; 1F7C bit $40: fortress intro already seen. Without it, beating the
                                    ;   last unbeaten boss plays the fortress cinematic ($80:9C07)
    db $00,$00,$00                  ; 1F7D-1F7F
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

; Last checkpoint index per stage id 00-0C (fortress entries come later).
CheckpointTable:
    db $00                          ; 00 intro
    db $02,$02,$02,$02,$02,$02,$02,$02 ; 01-08 Mavericks: third spawn point
    db $00,$00,$00,$00              ; 09-0C fortress
CheckpointTableEnd:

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

StagePicked:
    PHP
    SEP #$30
    STA.l $7E1F7A                   ; original: STA $1F7A
    JSR ApplyLoadout
    LDA.l $7E1F7A                   ; leave the picked stage's weapon unowned so its boss spawns
    BEQ +
    CMP #$09
    BCS +
    DEC
    ASL
    TAX
    LDA #$00
    STA.l $7E1F88,x
+   PLP
    INC $01                         ; original: INC $01 / INC $01 (D = $1E48)
    INC $01
    RTL

StageStartCheckpoint:
    PHP
    SEP #$30
    LDA.l $7E1F7A
    CMP.b #CheckpointTableEnd-CheckpointTable
    BCS +
    TAX
    LDA.l CheckpointTable,x
    BRA ++
+   LDA #$00
++  STA.l $7E1F81                   ; replaces STZ $1F81
    PLP
    LDA $1F7F                       ; original instruction; sets Z for the BEQ that follows
    RTL

assert pc() <= $870000
