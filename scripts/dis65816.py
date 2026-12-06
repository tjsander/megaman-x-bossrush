#!/usr/bin/env python3
"""Minimal 65816 disassembler for headerless LoROM images.
usage: dis65816.py ROM START_SNES END_SNES [--m8] [--x8]
Tracks REP/SEP for M/X width. Addresses like 2F:F2ED or AFF2ED."""
import sys
M=['BRK','ORA','COP','ORA','TSB','ORA','ASL','ORA','PHP','ORA','ASL','PHD','TSB','ORA','ASL','ORA',
'BPL','ORA','ORA','ORA','TRB','ORA','ASL','ORA','CLC','ORA','INC','TCS','TRB','ORA','ASL','ORA',
'JSR','AND','JSL','AND','BIT','AND','ROL','AND','PLP','AND','ROL','PLD','BIT','AND','ROL','AND',
'BMI','AND','AND','AND','BIT','AND','ROL','AND','SEC','AND','DEC','TSC','BIT','AND','ROL','AND',
'RTI','EOR','WDM','EOR','MVP','EOR','LSR','EOR','PHA','EOR','LSR','PHK','JMP','EOR','LSR','EOR',
'BVC','EOR','EOR','EOR','MVN','EOR','LSR','EOR','CLI','EOR','PHY','TCD','JML','EOR','LSR','EOR',
'RTS','ADC','PER','ADC','STZ','ADC','ROR','ADC','PLA','ADC','ROR','RTL','JMP','ADC','ROR','ADC',
'BVS','ADC','ADC','ADC','STZ','ADC','ROR','ADC','SEI','ADC','PLY','TDC','JMP','ADC','ROR','ADC',
'BRA','STA','BRL','STA','STY','STA','STX','STA','DEY','BIT','TXA','PHB','STY','STA','STX','STA',
'BCC','STA','STA','STA','STY','STA','STX','STA','TYA','STA','TXS','TXY','STZ','STA','STZ','STA',
'LDY','LDA','LDX','LDA','LDY','LDA','LDX','LDA','TAY','LDA','TAX','PLB','LDY','LDA','LDX','LDA',
'BCS','LDA','LDA','LDA','LDY','LDA','LDX','LDA','CLV','LDA','TSX','TYX','LDY','LDA','LDX','LDA',
'CPY','CMP','REP','CMP','CPY','CMP','DEC','CMP','INY','CMP','DEX','WAI','CPY','CMP','DEC','CMP',
'BNE','CMP','CMP','CMP','PEI','CMP','DEC','CMP','CLD','CMP','PHX','STP','JML','CMP','DEC','CMP',
'CPX','SBC','SEP','SBC','CPX','SBC','INC','SBC','INX','SBC','NOP','XBA','CPX','SBC','INC','SBC',
'BEQ','SBC','SBC','SBC','PEA','SBC','INC','SBC','SED','SBC','PLX','XCE','JSR','SBC','INC','SBC']
# addressing mode per low nibble pattern, built explicitly
A={}
def s(ops,mode):
    for o in ops: A[o]=mode
s([0x00,0x02,0x42],'imm8');s([0xC2,0xE2],'imm8')
for o in range(256):
    lo=o&0x1f
    if o in A: continue
    if lo==0x01: A[o]='(dp,X)'
    elif lo==0x03: A[o]='sr,S'
    elif lo in(0x04,0x05,0x06): A[o]='dp'
    elif lo==0x07: A[o]='[dp]'
    elif lo==0x09: A[o]='immM'
    elif lo in(0x0C,0x0D,0x0E): A[o]='abs'
    elif lo==0x0F: A[o]='long'
    elif lo==0x10: A[o]='rel'
    elif lo==0x11: A[o]='(dp),Y'
    elif lo==0x12: A[o]='(dp)'
    elif lo==0x13: A[o]='(sr,S),Y'
    elif lo in(0x14,0x15,0x16): A[o]='dp,X'
    elif lo==0x17: A[o]='[dp],Y'
    elif lo==0x19: A[o]='abs,Y'
    elif lo in(0x1C,0x1D,0x1E): A[o]='abs,X'
    elif lo==0x1F: A[o]='long,X'
    else: A[o]='imp'
fix={0x20:'abs',0x22:'long',0x4C:'abs',0x5C:'long',0x6C:'(abs)',0x7C:'(abs,X)',0xDC:'[abs]',0xFC:'(abs,X)',
0x80:'rel',0x82:'rell',0x62:'rell',0xF4:'abs',0xD4:'dp',0x44:'mv',0x54:'mv',0xA0:'immX',0xA2:'immX',0xC0:'immX',0xE0:'immX',
0x89:'immM',0x96:'dp,Y',0xB6:'dp,Y',0xBE:'abs,Y',0x14:'dp',0x1C:'abs',0x64:'dp',0x74:'dp,X',0x9C:'abs',0x9E:'abs,X',
0x34:'dp,X',0x3C:'abs,X',0x24:'dp',0x2C:'abs',0x04:'dp',0x0C:'abs',0xBC:'abs,X',0xB4:'dp,X',0x94:'dp,X',
0x0A:'imp',0x1A:'imp',0x2A:'imp',0x3A:'imp',0x4A:'imp',0x5A:'imp',0x6A:'imp',0x7A:'imp',0x8A:'imp',0x9A:'imp',0xAA:'imp',0xBA:'imp',0xCA:'imp',0xDA:'imp',0xEA:'imp',0xFA:'imp',
0x08:'imp',0x18:'imp',0x28:'imp',0x38:'imp',0x48:'imp',0x58:'imp',0x68:'imp',0x78:'imp',0x88:'imp',0x98:'imp',0xA8:'imp',0xB8:'imp',0xC8:'imp',0xD8:'imp',0xE8:'imp',0xF8:'imp',
0x0B:'imp',0x1B:'imp',0x2B:'imp',0x3B:'imp',0x4B:'imp',0x5B:'imp',0x6B:'imp',0x7B:'imp',0x8B:'imp',0x9B:'imp',0xAB:'imp',0xBB:'imp',0xCB:'imp',0xDB:'imp',0xEB:'imp',0xFB:'imp',
0x40:'imp',0x60:'imp',0x6B:'imp',0x00:'imm8',0x02:'imm8',0x42:'imm8'}
A.update(fix)
def off(a): return ((a>>16)&0x7f)*0x8000+(a&0x7fff)
def parse(t): t=t.replace(':','').replace('$',''); return int(t,16)
def main():
    rom=open(sys.argv[1],'rb').read(); a=parse(sys.argv[2])|0x800000; end=parse(sys.argv[3])|0x800000
    m8='--m8' in sys.argv; x8='--x8' in sys.argv
    while a<end:
        o=off(a); op=rom[o]; md=A[op]; mn=M[op]
        n={'imp':0,'imm8':1,'immM':1 if m8 else 2,'immX':1 if x8 else 2,'dp':1,'dp,X':1,'dp,Y':1,'(dp)':1,'(dp,X)':1,'(dp),Y':1,'[dp]':1,'[dp],Y':1,
           'sr,S':1,'(sr,S),Y':1,'rel':1,'abs':2,'abs,X':2,'abs,Y':2,'(abs)':2,'(abs,X)':2,'[abs]':2,'rell':2,'mv':2,'long':3,'long,X':3}[md]
        b=rom[o+1:o+1+n]; v=int.from_bytes(b,'little')
        if md=='rel': t=(a+2+(v-256 if v>127 else v))&0xffff|(a&0xff0000); arg=f'${t&0xffff:04X}'
        elif md=='rell': t=(a+3+(v-65536 if v>32767 else v))&0xffff; arg=f'${t:04X}'
        elif md.startswith('imm'): arg=f'#${v:0{2*n}X}'
        elif md=='mv': arg=f'${b[0]:02X},${b[1]:02X}'
        elif md=='imp': arg=''
        else: arg=md.replace('dp',f'${v:02X}',1) if 'dp' in md else md.replace('long',f'${v:06X}').replace('abs',f'${v:04X}') if md not in('sr,S','(sr,S),Y') else md.replace('sr',f'${v:02X}')
        if op==0xC2: m8=m8 and not v&0x20; x8=x8 and not v&0x10
        if op==0xE2: m8=m8 or bool(v&0x20); x8=x8 or bool(v&0x10)
        print(f'{a>>16&0xff:02X}:{a&0xffff:04X}  {" ".join(f"{x:02X}" for x in rom[o:o+1+n]):<12} {mn} {arg}')
        a+=1+n
main()
