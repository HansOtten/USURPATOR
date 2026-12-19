; https://home.hccnet.nl/h.g.muller/chess.html.
; https://www.chessprogramming.org/Harm_Geert_Muller
;
; Chess Program USURPATOR II
; as published in the book Computerschaak 1983 HG Muller Wolfkamp Uitgeverij
; See the book for the original listing.
;
;
; translated to English (based upon an anonymous CW Moser assembler formatted source)
; to standard 6502 assembler (TASM32)
; Target is KIM-1
; Hans Otten, March 2025
;
; December 2026: checked against the listing in the book (all addresses
; and bytes of the AIM 65 version are the same as in the book, apart from
; the work area) and fixed (marked FIX):
;  - the work area: DEKCNT started at $3600 instead of $3400, so the nine
;    levels of 64 bytes ran over TOREN ($3680), the pawn count per file
;    that the rook evaluation uses. Now as in the book: work area at
;    WORK ($3400), NOTA = WORK+576, TOREN = NOTA+64
;  - a missing ) in LDA #(DENK/256
;  - the I/O routines saved X in XSAV, a variable of the engine; now in
;    IOSAVX (zero page $DB)
;
; VT100: define VT100 for the VT100 version (screen like Q-Chess VT,
; legal moves only, check, mate and stalemate shown, levels 1-4).
; The VT100 code is at $4000-$4CFF, the engine is unchanged.
;
#DEFINE VT100
;
;
;    ***********************************
;    *       USURPATOR II              *
;    * CHESS  PROGRAM FOR THE 6502     *
;    * Author: H.G. MULLER             *
;    * COPYRIGHT 1983                  * 
;    ***********************************
;
; The program starts at $2000 and asks for input.
; A move is entered as begin-endfield, for example E2E4
; The move is checked for legality and if yes, performed.
; A '?' is typed if an error is found.
; The computer will perform a move if your press Return.
; The computer will now type all kind of information.
; Remove STATUS if not wanted.
; when the thinking has finished the number of the move and 
; the move is printed.
;
; The variable BUDGET determines the amount of time thinking.
; 7 is a good value for a fast game.
; Also adapt the instruction at SPEED ($2053)
;
; Memory use (KIM-1):
;   $0000-$00DB  zero page: the board BORD ($00-$3F), MARK ($40-$7F),
;                variables (the KIM-1 monitor uses $EF-$FF)
;   $00E0-$00E1  VT100 version only: text pointer
;   $0100-$01FF  stack, the engine also reads values on the stack
;   $2000-$2FBC  program
;   $32C0-$32FF  POSVAL table
;   $3300-$33FF  tables RANGE, XDIR, YDIR, GRP, PRICE, WTAB, BEG, RICHT,
;                SCOD
;   $3400-$3687  work area during the thinking: 9 levels of 64 bytes
;                (DEKCNT), NOTA ($3640) and TOREN ($3680)
;   $36FF        TTY version only: the byte STATUS prints
;   $4000-$4CFF  VT100 version only
; $0200-$1FFF is not used. RAM needed: $2000-$36FF for the TTY version,
; $2000-$4CFF for the VT100 version.
; 
;Parameters and External routines
;
SCHAAK 	= 	$3900
MAT 	= 	0-$2800
FMAT 	= 	0-$2300
OSTK 	= 	$107
SAVS 	= 	$106
SAVT 	= 	$105
BUDGET 		= 10
;
;
; Parameter
;
TPZ 	= 	120 		;Time (s) per move
MSCHK 	= 	0-SCHAAK
TIME 	= 	50000-2
;
; Variables
;
; zeropage
;
BORD 	= 	0
MARK 	= 	BORD+64
ETYD 	= 	MARK+64
MTYD 	= 	ETYD+2
KLEUR 	= 	MTYD+6
ZETTEN 	= 	KLEUR+1
DEPTH 	= 	ZETTEN+1
COST 	= 	DEPTH+1
MAXDEP 	= 	COST+1
MAXCOS 	= 	MAXDEP+1
STUK 	= 	MAXCOS+1
TOSTUK 	= 	STUK+1
MODE 	= 	TOSTUK+1
KCNT 	= 	MODE+1
TOX 	= 	KCNT+1
TOY 	= 	TOX+1
PROCES 	= 	TOY+1
ZET 	= 	PROCES+2
MAXVAL 	= 	ZET+3
STAVAL 	= 	MAXVAL+2
DYNVAL 	= 	STAVAL+2
LIMIT 	= 	DYNVAL+2
IPTR 	= 	LIMIT+2
SV 		= 	IPTR+1
OLDSV 	= 	SV+1
JPTR 	= 	OLDSV+1
RPTR 	= 	JPTR+1
BPTR 	= 	RPTR+1
TV 		= 	BPTR+1
OLDTV 	= 	TV+1
CLASS 	= 	OLDTV+1
WPTR 	= 	CLASS+1
PPTR 	= 	WPTR+1
XCNT 	= 	PPTR+1
YCNT 	= 	XCNT+1
XSAV 	= 	YCNT+1
SUM 	= 	XSAV+2
RANDOM 	= 	SUM+2
PASFLG 	= 	RANDOM+1
MOB 	= 	PASFLG+1
EINDSP 	= 	MOB+1
LAST 	= 	EINDSP+1
SPTR 	= 	LAST+1
TMP 	= 	SPTR+1
EXTRA 	= 	TMP+1
MVELD 	= 	EXTRA+1
ALARM 	= 	MVELD+1
AGRES 	= 	ALARM+1
LINE 	= 	AGRES+1
OMODE 	= 	LINE+1
NR 		= 	OMODE+1
PRISAV 	= 	NR+1
MOVDIR 	= 	PRISAV+1
KPOS 	= 	MOVDIR+1
KFLG 	= 	KPOS+1
TICKS 	= 	KFLG+1
TNOD 	= 	TICKS+1
DFLG 	= 	TNOD+1
MOB2 	= 	DFLG+1
VFLG 	= 	MOB2+1
BONUS 	= 	VFLG+1
OKFLG 	= 	BONUS+1
PFLG 	= 	OKFLG+1
KP1 	= 	PFLG+1
KP2 	= 	KP1+1
CODE 	= 	KP2+1
SFLG 	= 	CODE+1
SST 	= 	SFLG+1
DREIG 	= 	SST+1
S2FLG 	= 	DREIG+1
BDT 	= 	S2FLG+1
DEKCNT 	= 	BDT+2
DEKFLG 	= 	DEKCNT+2
SDIF 	= 	DEKFLG+1
PANIK 	= 	SDIF+1
MFLG 	= 	PANIK+1
IOSAVX	= 	MFLG+1		; FIX: I/O routines save X here, not in XSAV
EZERO 	= 	IOSAVX+1
;
		.ORG $32C0

POSVAL	.BYTE 	0,   3, 10, 15, 15, 10, 3,  0
		.BYTE 	5,  20, 25, 28, 28, 30, 20, 5
		.BYTE 	10, 30, 42, 45, 45, 42, 30, 10
		.BYTE 	15, 35, 45, 50, 50, 45, 35, 15
		.BYTE 	15, 35, 45, 50, 50, 45, 35, 15
		.BYTE 	10, 30, 42, 45, 45, 42, 30, 10
		.BYTE 	5,  20, 25, 28, 28, 30, 20,  5
		.BYTE 	0,   3, 10, 15, 15, 10,  3,  0
;
;
; Main program
; Initializaton then goto command loop
; ERLP for input, also usable as warm start.
;
	.ORG $2000
;
START	JSR 	INIT
MAIN 	LDX 	#$FF
		TXS
LOOP 	JSR 	WTYD
		LDA  	SV
		STA  	OLDSV
		LDA  	TV
		STA  	OLDTV
		LDA  	IPTR
		ORA 	#$80 		; remove at speed chess
		STA  	SV
		LDA  	BPTR
		ORA 	#$80 		; remove at speed chess
		STA  	TV
		LDX  	MOB
		LDA  	MOB2
		STA  	MOB
		STX  	MOB2
		INC  	NR
ERLP 	JSR 	INLEES
		LDX 	T1CL 		; get random value of 
		STX  	RANDOM 		; low byte timer
		JSR 	MTMOB
		JSR 	KTEL
		LDA  	ZET
		BMI 	M1A
		JMP M1
;
; Make our own move. Place chess marks, and check how much we are below.
; Number of chess pieces at every move as bonus 
; then check depth by giving MAXCOS a value
; MOB and MOB@ sitauation check
; LDG to think up a move and print the move
;
M1A 	JSR 	WIS
		JSR 	EVAL
		LDA  	SDIF
		ASL 	A
		CLC	
		ADC  	SUM+1
		ASL 	A
		ASL 	A
		ASL 	A
		STA  	BONUS
		LDA 	#0
		STA  	EINDSP
		STA  	TNOD
SPEED 	LDA 	#(BUDGET&$FF)
		LDX  	MOB
		CPX 	#26
		BCS 	M5
		INC  	EINDSP
		LDY  	DFLG
		BNE 	M5C
		TAY
		INY
		TXA
		CLC
		ADC  	MOB2
		CMP 	#50
		TYA
		BCS 	M5C
		CLC
		ADC 	#2
M5C 	LDY  	PFLG
		BEQ 	M5B
		LDY  	KFLG
		BNE 	M5
M5B 	CPX 	#11
		BCC 	M5A
		LDX  	MOB2
		CPX 	#11
		BCS 	M5
M5A 	ADC 	#2
M5 		STA  	MAXCOS
		SEI
		LDA  	MTYD
		CMP  	ETYD
		LDA  	MTYD+1
		SBC  	ETYD+1
		CLI
		BCS 	NTN
		LDA 	#$80
		STA  	TNOD
		LDA  	MAXCOS
		SEC
		SBC 	#3
		STA  	MAXCOS
NTN 	LDX 	#(DENK&$FF)
		STX  	PROCES
		LDX 	#(DENK/256)
		STX  	PROCES+1
		LDA 	PRIFLG 			; save AIM printer state
		STA  	PRISAV
		LDA 	#0
		STA 	PRIFLG 			; stop printer when thinking
#IFNDEF VT100
		JSR 	CRLF 			; new line
#ENDIF
		JSR 	LDG
		JSR 	STATUS 			; print status info
		LDA  	PRISAV 			; restore printer state
		STA 	PRIFLG
		LDX  	DYNVAL
		LDY  	DYNVAL+1
		LDA  	ZETTEN
		BNE 	X0
		JMP 	EINDE
X0 		CPX 	#(SCHAAK&$FF)
		BNE 	X1
		CPY 	#(SCHAAK/256)
		BNE 	X1
		JMP 	WIN
X1 		LDA  	ZET
		STA  	IPTR
		LDA  	ZET+1
		STA  	BPTR
		STA  	LAST
		LDA  	ZET+2
		STA  	MODE
		STA  	OMODE
		JSR 	DOEZET
#IFNDEF VT100
		JSR 	CRLF 			; new line
		LDA  	NR
		LSR 	A
		JSR 	NUMA 			; print number of move
		JSR 	BLANK 			; print space
		JSR		PZET
		JSR 	BLANK 			; print space
#ENDIF
BACK 	JMP 	LOOP
;
; Read a move from keyboard
; If RETURN pressed then return $FF
; else read move and place in ZET and ZET+1
;
#IFDEF VT100
INLEES	JMP	VTIN			; VT100: own input routine
#ELSE
INLEES 	JSR 	INALL 			; read first character
		CMP 	#$0D
		BNE 	ILS1
		LDA 	#$FF
		STA  	ZET
		RTS
#ENDIF
ILS1 	JMP 	LZET
;
; Test of move entered is valid, check castling also
; by calling SCAN2, the move generator with ZTST as PROCES.
; then do the move
;
M1 		LDA 	#(ZTST&$FF)
		STA  	PROCES
		LDA 	#(ZTST/256)
		STA  	PROCES+1
		LDA 	#0
		STA  	OKFLG
		STA  	EXTRA
		JSR 	SCAN2
		LDA  	OKFLG
		BNE 	REG
		JMP 	ERR
REG 	LDA  	ZET
		STA  	IPTR
		LDA  	ZET+1
		STA  	BPTR
		LDA  	ZET+2
		STA  	MODE
		STA  	OMODE
#IFNDEF VT100
		JSR 	CRLF 			; new line
#ENDIF
		JSR 	DOEZET
		LDA  	BPTR
		STA  	LAST
		JMP 	LOOP
;
; End of chess game, determine checkmate or stalemate and print messsage
;
EINDE 	CPX 	#(FMAT&$FF)
		BNE 	M2
		CPY 	#(FMAT/256)
		BNE 	M2
		LDX 	#MES4-MES1
		BNE 	M3
M2 		LDX 	#MES5-MES1
#IFDEF VT100
M3		JMP	VTEND			; VT100: game over
#ELSE
M3 		JSR 	PRT
		JMP 	MONIT 		; return to monitor
#ENDIF
WIN 	LDX 	#MES6-MES1
		BNE M3
;
; Read move, first character is already in A
;
LZET 	JSR 	CK1
		STA  	ZET
		JSR 	CHECK
		STA  	ZET+1
		RTS
CHECK 	JSR 	INALL 		; read character of field
CK1 	SEC
		SBC 	#'A'
		BCC 	ERR
		CMP 	#8
		BCS 	ERR
		STA  	TMP
		JSR 	INALL 		; read number of field
		SEC
		SBC 	#'1'
		BCC 	ERR
		CMP 	#8
		BCS 	ERR
		EOR 	#7
		ASL	 	A
		ASL 	A
		ASL 	A
		ORA  	TMP
		RTS
#IFDEF VT100
ERR		JMP	VTERR			; VT100: move refused
#ELSE
ERR 	LDX 	#MES3-MES1
		JSR 	PRT
#ENDIF
		LDX 	#$FF
		TXS
		JMP 	ERLP
;
; Print the move
;
PZET 	LDA  	ZET
		JSR 	PVELD
		LDA  	ZET+1
PVELD 	PHA
		AND 	#7
		CLC
		ADC 	#'A'
		JSR 	OUTALL 		; print character of field
		PLA
		LSR 	A
		LSR 	A
		LSR 	A
		EOR 	#7
		CLC
		ADC 	#'1'
		JMP 	OUTALL 		; print number of field
;
; check in case DEKFLG set if played move is ALARM piece
; if not cancel to prevent thinking from this state 
;
SCAN0 	LDA  	DEKFLG
		BEQ 	LDG
		LDX 	#(COMP&$FF)
		STX  	PROCES
		LDX 	#(COMP/256)
		STX  	PROCES+1
		LDY  	ALARM
		LDA 	#0
		STA 	(DEKCNT),Y
		STA  	DEKFLG
		LDX  	BPTR
		INX
		TXA
		DEX
		AND 	#$3F
		STA  	MVELD
		JSR 	WISSEL
		JSR 	NVELD
		JSR 	WISSEL
		LDX 	#(DENK&$FF)
		STX  	PROCES
		LDX 	#(DENK/256)
		STX  	PROCES+1
		LDY  	ALARM
		LDA 	(DEKCNT),Y
		BNE 	LDG
		DEC  	DEKFLG
		RTS
;
; Do a chess test to see if we can capture the king.
; Call the move generator with STE1 as PROCES.
; Also determine which piece to start moves in SST
; Only do this if it worthwhile (there are still 3 budget points)
;
LDG 	LDA  	DREIG
		STA 	 SST
		LDA  	COST
		CLC
		ADC 	#3
		CMP  	MAXCOS
		BCC 	VLG
		LDA  	EXTRA
		CMP 	#(MSCHK/256)
		BEQ 	VLG
		LDA  	PASFLG
		BMI 	SCAN1
VLG 	LDA 	#(STE1&$FF)
		STA  	PROCES
		LDA 	#(STE1/256)
		STA  	PROCES+1
		LDY 	#63
DKLP 	LDA 	#0
		STA 	(DEKCNT),Y
		LDA 	BORD,Y
		AND 	#$BF
		STA 	BORD,Y
		DEY
		BPL 	DKLP
		JSR 	SCAN
		LDA 	#(DENK&$FF)
		STA  	PROCES
		LDA 	#(DENK/256)
		STA  	PROCES+1
		LDX  	MAXVAL+1
		CPX 	#(SCHAAK/256)
		BNE 	SCAN1
		JMP 	CUTOFF
;
; Perform a pre analysis to see if the latest move of the opponent
; attacks something, by calling the move generetor after changings sides
; with KIJK as PROCES
;
SCAN1 	LDX 	#0
		STX 	EXTRA
		STX  	MFLG
		DEX
		STX  	ALARM
		LDA  	SFLG
		BEQ 	SZ
		LDX  	PASFLG
		INX
		BMI 	SCAN
		BPL 	SZET
SZ 		LDA  	PASFLG
		BMI 	SCAN
SZET 	LDA  	STUK
		AND 	#7
		CMP 	#6
		BEQ 	MD0
		CMP 	#3
		BCC 	MD0
		LDX  	JPTR
		LDA 	GRP,X
		LDX  	TOSTUK
		BEQ 	MD1
MD0 	LDA 	#5
MD1 	STA  	MOVDIR
		LDX 	#(KIJK&$FF)
		STX  	PROCES
		LDX 	#(KIJK/256)
		STX  	PROCES+1
		JSR 	WISSEL
		LDX  	TV
		INX
		TXA
		AND 	#$3F
		STA  	MVELD
		JSR 	SCAN2
		JSR 	WISSEL
		LDX 	#(DENK&$FF)
		STX  	PROCES
		LDX 	#(DENK/256)
		STX  	PROCES+1
		LDA  	MFLG
		BEQ 	PFP1
		LDA 	#0
		LDX  	EXTRA
		CPX 	#(SCHAAK/256)
		BEQ 	PFP1
		LDA 	#$F0
PFP1 	SEC
		SBC  	EXTRA
		STA  	EXTRA
SCAN 	LDX 	#(MSCHK&$FF)
		STX  	MAXVAL
		LDX 	#(MSCHK/256)
		STX  	MAXVAL+1
		LDX  	SST
		STX  	MVELD
SCAN3 	LDX 	#0
		STX  	ZETTEN
;
; MOVE generator
; generate all moves for the player on set. 
; For every Move foud put rouine pointed at by PROCES on.
; Start searching the baord for own pieces, start at MVELD
; if not moves foudn check if MATE or STALE
;
SCAN2 	LDX  	MVELD
NVELD 	LDA 	 BORD,X
		BEQ 	NOSTUK
		STA  	STUK
		AND 	#8
		CMP  	KLEUR
		BNE 	NOSTUK
		JMP 	MIJNST
NOSTUK 	INX
		TXA
		AND 	#$3F
		TAX
		CPX  	MVELD
		BNE 	NVELD
		LDA  	ZETTEN
		BNE 	CUTOFF
		INC  	ZETTEN
		LDX 	#(STEST&$FF)
		STX  	PROCES
		LDX 	#(STEST/256)
		STX  	PROCES+1
		JSR 	WISSEL
		JSR 	SCAN2
		JSR 	WISSEL
		LDX 	#(DENK&$FF)
		STX  	PROCES
		LDX 	#(DENK/256)
		STX  	PROCES+1
		LDX 	#0
		STX  	ZETTEN
		LDX  	DYNVAL
		LDY  	DYNVAL+1
		CPX 	#(SCHAAK&$FF)
		BNE 	PAT
		CPY 	#(SCHAAK/256)
		BNE 	PAT
		LDX 	#(MAT&$FF)
		LDY 	#(MAT/256)
		JMP 	RET
PAT 	JSR 	EVAL
		JMP 	RET
;
; Finished, the value of the play is in MAXVAL 
; if negative, we give a bonus for delayed loss
;
CUTOFF 	LDX  	MAXVAL
		LDY  	MAXVAL+1
RET 	STX  	DYNVAL
		STY  	DYNVAL+1
		BIT  	DYNVAL+1
		BPL 	STS2
		TYA
		LSR 	A
		ROR  	DYNVAL
		LSR 	A
		ROR  	DYNVAL
		LSR 	A
		ROR  	DYNVAL
		ORA 	#$E0
		TAY
		TXA
		SEC
		SBC  	DYNVAL
		STA  	DYNVAL
		LDA  	DYNVAL+1
		STY  	DYNVAL+1
		SBC  	DYNVAL+1
		STA  	DYNVAL+1
STS2 	RTS
;
; See if we can capture the king. 
; Also check if we can capture the last played piece, noted in SST 
;
STE1 	INC  	ZETTEN
		LDA  	TV
		AND 	#$3F
		CMP  	BPTR
		BNE 	STEST
		LDA  	IPTR
		STA  	SST
STEST 	LDA  	TOSTUK
		AND 	#7
		CMP 	#6
		BNE 	STS1
		JMP 	BAD
STS1 	RTS
;
; Strings
;
MES1	.BYTE 	$0D, $0A, $0
MES3 	.BYTE 	'?',0
MES4 	.TEXT 	" IK STA MAT"
		.BYTE	0
MES5 	.TEXT	" IK STA PAT"
		.BYTE	0
MES6 	.TEXT	" IK WIN!"
		.BYTE	0
;
; Found a piece, check which direction to move in RANGE table
;
MIJNST 	LDA  	STUK
		AND 	#7
		ASL 	A
		ASL 	A
		ASL 	A
		ASL 	A
		CLC
		ADC 	#$0F
		STA  	RPTR
		LDA 	#$0F
		STA  	JPTR
		STX  	IPTR
NDIR 	LDX  	RPTR
		LDA 	RANGE,X
		BEQ 	BREAK
		BPL 	VALDIR
		EOR 	#$FF
		STA  	RPTR
		AND 	#$0F
		STA  	JPTR
BREAK 	DEC  	RPTR
		DEC  	JPTR
		BPL 	NDIR
		LDX  	IPTR
		JMP 	NOSTUK
;
; A direction for the ove has been found. Follow that direction
; KCNT hsows how much we can go, BPTR the target field
; The move is also classified.
; VFLG BUSINESS is to prevent two free Queen moves.
;
VALDIR 	STA		MODE
		AND 	#$0F
		STA  	KCNT
		LDA  	VFLG
		CMP  	DEPTH
		BCC 	NL3
		LDA 	#0
		STA  	VFLG
NL3 	LDY  	IPTR
		CPY  	OLDTV
		BNE 	L1
		LDA  	STUK
		AND 	#7
		CMP 	#5
		BNE 	NL1
		LDA  	VFLG
		BNE 	L1
		LDA  	DEPTH
		STA  	VFLG
NL1 	LDA 	#2
		JMP 	NL2
L1 		LDA 	#0
NL2 	STA  	CLASS
		TYA
		AND 	#7
		STA  	TOX
		EOR  	IPTR
		STA  	TOY
;
; Generate next field of line, and check if a piece there on the baord. 
; If the piece is from the opponent the move is legal.
;
NZET 	LDX  	JPTR
		LDA  	TOX
		CLC
		ADC 	XDIR,X
		STA		TOX
 		AND 	#$F8
 		BNE 	BREAK
 		LDA 	TOY
 		CLC 	
 		ADC 	YDIR,X
 		STA 	TOY
 		AND 	#$C7
 		BNE 	BREAK
 		LDA 	TOX
 		ORA 	TOY
 		STA 	BPTR
 		TAX 	
 		LDA 	BORD,X
 		STA 	TOSTUK
 		LDX 	PROCES
 		CPX 	#(DENK&$FF)
 		BEQ 	L4D
 		CPX 	#(ZTST&$FF)
 		BEQ 	L4D
 		LDA 	MODE
 		AND 	#$10
 		BNE 	L4D
 		LDY 	#1
 		LDA 	STUK
 		AND 	#7
 		CMP 	#2
 		BCS 	L4G
 		LDX 	BPTR
 		LDA 	BORD,X
 		BEQ 	L4G
 		PHA 	
 		ORA 	#$40
 		STA 	BORD,X
 		PLA 	
 		AND 	#$40
 		BNE 	L4H
 		LDA 	TOSTUK
 		AND 	#7
 		CMP 	#2
 		BCS 	L4G
L4H 	LDY 	#3
L4G 	STY 	TMP
 		LDX 	PROCES
 		LDY 	BPTR
 		LDA 	(DEKCNT),Y
 		CPX 	#(KIJK&$FF)
 		BNE 	L4E
 		CLC 	
 		ADC 	TMP
 		JMP 	L4F
L4E 	SEC 	
 		SBC 	TMP
L4F 	STA 	(DEKCNT),Y
 		LDA 	TOSTUK
 		AND 	#8
 		CMP 	KLEUR
 		BNE 	L4D
 		EOR 	TOSTUK
 		ASL 	A
 		ASL 	A
 		ASL 	A
 		ASL 	A
 		CMP 	#$60
 		BEQ 	L4D
 		CLC 	
 		ADC 	JPTR
 		TAX 	
 		LDA 	RANGE,X
 		BEQ 	L4D
 		BMI 	L4D
 		DEC 	KCNT
 		BEQ 	LBR
 		STA 	MODE
 		AND 	#$0F
 		CMP 	KCNT
 		BCS 	JNZ
 		STA 	KCNT
JNZ 	JMP 	NZET
L4D 	LDY 	CLASS
 		LDA 	TOSTUK
 		BNE 	L5A
 		LDA 	#$20
 		BIT 	MODE
 		BEQ 	L4C
 		JMP 	GEP
L5A 	AND 	#8
 		CMP 	KLEUR
 		BNE 	L4A
LBR 	JMP 	BREAK
L4A 	INY 	
 		LDA 	#$10
 		BIT 	MODE
 		BNE 	LBR
L4C 	TYA 	
 		LDY 	BPTR
L5 		CPY 	SV
 		BNE 	L2
 		ORA 	#4
L2 		CPY 	OLDSV
 		BNE 	L3
 		ORA 	#8
L3 		CPY 	TV
 		BNE 	L4B
 		ORA 	#$10
L4B 	STA 	CLASS
 		    	
;
; We found a Move.Mow call proces with what to perform the move.
; if we capture then continue. 
; if the piece is at the end of its reach (KCNT) we stop.
; Exceptiosn for pawns at row 2, castling ..
;
		JSR		INDIR
 		LDA 	CLASS
 		LSR 	A
 		BCS 	L7
 		DEC 	KCNT
 		BNE 	NZ
 		INC 	KCNT
 		LDA 	RPTR
 		LDY 	TOY
 		CMP 	#3
 		BNE 	L6
 		CPY 	#$28
 		BNE 	L7
NZ 		JMP 	NZET
L6 		CMP 	#$11
 		BNE 	L7A
 		CPY 	#$10
 		BEQ 	NZ
L7		JMP 	BREAK
L7A 	LDA 	MODE
 		AND 	#$40
 		BEQ 	L7
 		LDA 	STUK
 		BPL 	L7
 		LDA 	EXTRA
 		CMP 	#(MSCHK/256)
 		BEQ 	L7
 		JSR 	HOEK
 		LDA 	BORD,X
 		BPL 	L7
 		TXA 	
 		EOR 	#1
 		TAX 	
 		LDA 	BORD,X
 		BNE 	L7
 		LDA 	MODE
 		AND 	#$BF
 		ORA 	#$90
 		STA 	MODE
 		JMP 	NZET
GEP 	INY 	
 		LDA 	TV
 		AND 	#$7F
 		TAX 	
 		LDA 	BORD,X
 		EOR 	STUK
 		CMP 	#9
 		BNE 	L7
 		LDA 	SV
 		CLC 	
 		ADC 	TV
 		LSR 	A
 		TAX 	
 		EOR 	SV
 		AND 	#7
 		BNE 	L7
 		CPX 	BPTR
 		BNE 	L7
 		LDA 	MODE
 		ORA 	#$88
 		STA 	MODE
 		JMP 	L4C
INDIR 	JMP		(PROCES) 	
;
; This is where the actual thinking is done. 
; First illegal castlings are intercepted
; If repeat of moves is detected we check the costs.
; If not the move is given EXTRA.
;
DENK 	LDA 	TOSTUK
		AND 	#7
		CMP 	#6
		BEQ 	BAD
		LDA 	OMODE
		AND 	#$88
		CMP 	#$80
		BNE 	GOOD
		LDA 	SV
		CLC	
		ADC 	TV
		LSR 	A
		CMP 	BPTR
		BNE 	GOOD
BAD 	LDX 	#(SCHAAK&$FF)
		LDY 	#(SCHAAK/256)	
		STX 	MAXVAL	
		STY 	 MAXVAL+1	
		JMP 	L12
GOOD 	LDA 	OLDSV
		AND 	#$3F
		CMP 	BPTR
		BNE 	PROC
		LDA 	OLDTV
		AND 	#$3F
		CMP 	IPTR
		BNE 	PROC
		TSX	
		LDA 	SAVT,X
		AND 	#$3F
		CMP 	SV
		BNE 	PROC
		LDA 	SAVS,X
		AND 	#$3F
		CMP 	TV
		BNE 	PROC
		JSR 	EVAL
L9A 	STX 	STAVAL
		STY 	STAVAL+1
		JMP 	L8A
;
; Determine if we wanto do the move
; Costs must be lower than maxcos
;
PROC 	LDA 	DEPTH
		BNE 	L8B
		JSR 	STATUS 			; PRINT STATUS INFO
L8B 	LDA 	#0
		STA 	S2FLG
		STA 	SFLG
		STA 	DEKFLG
		LDX 	DEPTH
		CPX 	PANIK
		BCS 	L8C
		STA 	PANIK
L8C 	LDA 	EXTRA
		CMP 	#(MSCHK/256)
		BNE 	L903
		JMP 	L9H
L903 	LDA 	STUK
		JSR 	PTB
		BNE 	L901
		LDY 	TOY
		CPY 	#8
		BEQ 	L902
		CPY 	#$30
		BNE 	L901
L902 	LDX 	PANIK
		BNE 	L901
		LDX 	DEPTH
		INX	
		STX 	PANIK
		LDA 	STUK
		ORA 	#$10
		LDY 	IPTR
		STA 	BORD,Y
		JMP 	L9M
L901 	TAX	
		LDA 	SCOD,X
		LDX 	BPTR
		AND 	MARK,X
		BEQ 	L9I
		LDX 	TV
		LDA 	BORD,X
		AND 	#7
		CMP 	#6
		BNE 	WS2
		LDA 	EINDSP
		BNE 	WS2
WS1 	INC 	S2FLG
WS2 	LDX 	PASFLG
		INX	
		BMI 	L9I
		INC 	SFLG
		LDA 	STUK
		AND 	#7
		CMP 	#2
		BEQ 	WS3
		LDA 	EINDSP
		BEQ 	WS3
		TSX	
		LDA 	$114,X
		CMP 	#(MSCHK/256)
		BNE 	L9I
		LDA 	$116,X
		CMP 	IPTR
		BNE 	WS3
		LDY 	JPTR
		LDA 	XDIR,Y
		CLC	
		ADC 	YDIR,Y
		CMP 	$117,X
		BNE 	L9I
WS3 	LDY 	BPTR
		LDX 	PASFLG
		BPL 	WS4
		LDA 	(DEKCNT),Y
		CMP 	#$FF
		BNE 	WS4
		LDX 	BPTR
		CPX 	SV
		BEQ 	L9I
WS4 	LDA 	(DEKCNT),Y
		BPL 	L9I
WSK 	LDA 	CLASS
		ORA 	#1
		TAX	
		JMP 	L9I1
L9I 	LDX 	CLASS
L9I1 	LDA 	COST
		CLC	
		ADC 	PRICE,X
		CMP 	MAXCOS
		BCS 	L9P
		JMP 	L9
L9P 	LDA 	EXTRA
		CMP 	#(MSCHK/256)
		BNE 	L9J1
		LDX 	PASFLG
		INX	
		BPL 	L9J
		JMP 	L8
L9J1 	LDX 	PASFLG
		BMI 	L9N8
		CMP 	#$F1
		BMI 	L9E
;
; The mov is too expensive, pasflg indicates first time
; check alarm and do the move if this move fights this
;
L9H 	LDA 	ALARM
		BMI 	L9N8
		CMP 	IPTR
		BEQ 	L9E
		LDA 	AGRES
		AND 	#$3F
LLP 	CMP 	BPTR
		BEQ 	L9E
		CLC	
		ADC 	LINE
		CMP 	ALARM
		BNE 	LLP
		JMP 	L9C
L9E 	LDA 	EXTRA
		CMP 	#(MSCHK/256)
		BEQ 	L9I
L9J 	DEC 	 PASFLG
		JSR 	STAT
		LDA 	COST
		JSR 	DYNAM
		INC 	PASFLG
		LDA 	DEKFLG
		BPL 	L9D1
		INC 	DEKFLG
		JMP 	L9N
L9D1 	JMP 	L9D
L9C 	LDA 	EXTRA
		CMP 	#(MSCHK/256)
		BNE 	L9N1
		JMP 	L8
L9N8 	JMP 	L9N
L9N1 	LDA 	AGRES
		BPL 	L9N
		LDY 	ALARM
		LDA 	STUK
		AND 	#7
		TAX	
		CMP 	#2
		BCC 	L9N2
		LDA 	(DEKCNT),Y
		CMP 	#1
		BNE 	L9N
L9N2 	TYA	
		AND 	#7
		SEC	
		SBC 	TOX
		STA 	TMP
		BEQ 	TD
		TYA	
		SEC	
		SBC 	TOY
		LSR 	A
		LSR 	A
		LSR 	A
		BEQ 	TD
		STA 	XSAV
		AND 	#$10
		BEQ 	L9N7
		LDA 	#$E0
L9N7 	ORA 	XSAV
		TAY	
		CMP 	TMP
		BEQ 	DL
		CLC	
		ADC 	TMP
		BEQ 	DL
		CPX 	#2
		BNE 	L9N
		LDX 	#10
L9N4 	STX 	TMP
		LDA 	LAST
		PHA	
		LDA 	BPTR
		STA 	LAST
		LDA 	ALARM
		JSR 	DIF
		TAX	
		PLA	
		STA 	LAST
		CPX 	TMP
		BCS 	L9N
		JMP 	L9J
L9N6 	TXA	
		ASL 	A
		SEC	
		SBC 	#1
		STY 	TMP
		CMP 	TMP
		BNE 	L9N
		JMP 	L9J
TD 		LDA 	#4
		BNE 	L9N3
DL 		CPX 	#2
		BCC 	L9N6
		LDA 	#2
L9N3 	AND 	SCOD,X
		BEQ 	L9N5
		INC 	DEKFLG
		JMP 	L9J
L9N5 	CPX 	#6
		BEQ 	L9N4
;
; In the end game pawn promotions 
;
L9N 	LDA 	KFLG
		BEQ 	L9F
		LDA 	OLDTV
		CMP 	IPTR
		BNE 	KR1
		LDA 	STUK
		JSR 	PTB
		BEQ 	L9M1
KR1 	LDX 	TV
		JSR 	PT2
		BNE 	L9F
		LDA 	STUK
		AND 	#7
		CMP 	#6
		BEQ 	DTST
		CMP 	#3
		BCS 	L9F
		BNE 	L9R
DTST 	LDA 	LAST
		PHA	
		LDA 	TV
		ASL 	A
		SEC	
		SBC 	SV
		STA 	LAST
		LDA 	BPTR
		JSR 	DIF
		STA 	TMP
		LDA 	TV
		STA 	LAST
		LDA 	IPTR
		JSR 	DIF
		TAX	
		PLA	
		STA 	LAST
		CPX 	TMP
		BCS 	L9M2
L9R 	LDY 	#$F8
		JMP 	L9Q
;		
;
;
L9F 	LDA 	STUK
		JSR 	PTB
		BNE 	L90
		LDA 	TOY
L9M1 	BEQ 	L9M
		CMP 	#$38
		BEQ 	L9M
		LDA 	TOX
		BEQ 	L90
		CMP 	#7
		BEQ 	L90
		LDA 	KLEUR
		EOR 	#8
		ASL 	A
		SEC	
		SBC 	#8
		CLC	
		ADC 	BPTR
		TAX	
		DEX	
		JSR 	BUIT
		BCC 	L90
		INX	
		INX	
		JSR 	BUIT
L9M2	BCS 	L9M
L90		LDX 	DEPTH
		CPX 	PANIK
		BEQ 	L9M
		LDA 	MODE
		BPL 	L9Q1
		LDY 	EXTRA
		LDX 	#15
		JMP 	L9A
L9Q1	LDY 	EXTRA
L9Q 	LDX 	S2FLG
		BEQ 	L9Q2
		LDX 	DFLG
		BEQ 	L9Q3
		INY	
L9Q3 	LDX 	#$C0
L9Q2 	LDA 	PASFLG
		BMI 	L9Q6
		STY 	TMP
		STX 	XSAV
		LDY 	BPTR
		LDA 	TOSTUK
		JSR 	WAARDE
		BEQ 	L9Q5
		CLC	
		ADC 	TMP
		STA 	TMP
L9Q4 	LDA 	(DEKCNT),Y
		BMI 	L9Q5
		LDA 	STUK
		JSR 	WAARDE
		EOR 	#$FF
		SEC	
		ADC 	TMP
		STA 	TMP
L9Q5 	LDY 	TMP
		LDX 	XSAV
L9Q6 	JMP 	L9A
L9M 	LDA 	COST
L9 		PHA	
		JSR 	STAT
		PLA	
		JSR 	DYNAM
		LDX 	IPTR
		LDA 	STUK
		STA 	BORD,X
L9D 	LDX 	DYNVAL
		LDY 	DYNVAL+1
		CPX 	#(SCHAAK&$FF)
		BNE 	X2
		CPY 	#(SCHAAK/256)
		BEQ 	L8
;
; Calculate total value of move dynamic (STAVAL_DYNVAL)
;
X2 		SEC
		LDA  	STAVAL
		SBC  	DYNVAL
		STA  	STAVAL
		LDA  	STAVAL+1
		SBC  	DYNVAL+1
		STA  	STAVAL+1
L8A 	INC  	ZETTEN
		LDA  	STAVAL
		LDY  	STAVAL+1
		CPY  	MAXVAL+1
		BMI  	L8
		BNE  	L10
		CMP  	MAXVAL
		BCC  	L8
		BEQ  	L8
L10 	STA  	MAXVAL
		STY  	MAXVAL+1
		CPY  	LIMIT+1
		BMI  	L11
		BNE  	L12
		CMP  	LIMIT
		BCS  	L12
L11 	LDA  	EXTRA
		CMP  	#(MSCHK/256)
		BEQ  	L11A
		CMP  	#$F1
		BPL  	L11B
		CLC	
		ADC 	#16
		CMP  	STAVAL+1
		BPL  	L11A
		STA  	EXTRA
L11B 	TYA	
		BMI  	L11A
		LDA  	#$FF
L11C 	STA  	ALARM
L11A 	LDA  	DEPTH
		BNE  	L8
		LDA  	BPTR
		STA  	ZET+1
		LDA  	IPTR
		STA  	ZET
		LDA  	MODE
		STA  	ZET+2
L8 		RTS	
L12 	PLA	
		PLA	
		LDA  	IPTR
		STA  	DREIG
		JMP  	CUTOFF
;
; DYMAM calculates situation after the move by thinking for the opponent in DYNVAL
; The whole needs to be save on the stack, just enough space for 9 plies
; alfa beta algorithm calculates new value
;	
OVFLW 	LDX  	#0
		STX  	DYNVAL
		STX  	DYNVAL+1
		RTS	
DYNAM 	LDY  	DEPTH
		INY	
		CPY  	MAXDEP
		BCS  	OVFLW
		STA  	TMP
		CPY  	#2
		BCC  	ZL1
		TSX	
		LDA  	$110,X
		SEC	
		SBC  	$112,X
		STA  	XCNT
		LDA  	$10F,X
		SBC  	$111,X
		STA  	YCNT
		BPL  	NB1
		LDX  	XCNT
		LSR  	A
		ROR  	XCNT
		LSR  	A
		ROR  	XCNT
		ORA  	#$C0
		PHA	
		TXA	
		CLC	
		ADC  	XCNT
		STA  	XCNT
		PLA	
		ADC  	YCNT
		STA  	YCNT
NB1 	CMP  	MAXVAL+1
		BMI  	ZL1
		BNE  	ZL2
		LDA  	XCNT
		CMP  	MAXVAL
		BCS  	ZL2
ZL1 	LDA  	MAXVAL
		STA  	XCNT
		LDA  	MAXVAL+1
		STA  	YCNT
ZL2 	LDA  	STAVAL
		SEC	
		SBC  	XCNT
		STA  	XCNT
		LDA  	STAVAL+1
		SBC  	YCNT
		STA  	YCNT
		LDX  	TMP
		LDA  	PASFLG
		BPL  	NCT
		LDA  	KFLG
		ORA  	SFLG
		BNE  	NCT
		TXA	
		CLC	
		ADC  	#4
		CMP  	MAXCOS
		BCC  	NCT
		LDA  	YCNT
		BPL  	NCT
		JMP  	OVFLW
NCT 	STY  	DEPTH
		LDA  	COST
		PHA	
		STX  	COST
		JSR  	DOEZET
		LDA  	DEKCNT
		CLC	
		ADC  	#64
		STA  	DEKCNT
		BCC  	NDK
		INC  	DEKCNT+1
NDK 	LDX  	BPTR
		LDY  	IPTR
		JSR  	UPDAT
		LDA  	MVELD
		PHA	
		LDA  	LINE
		PHA	
		LDA  	AGRES
		PHA	
		LDA  	ALARM
		PHA	
		LDA  	EXTRA
		PHA	
		LDA  	OMODE
		PHA	
		LDA  	MODE
		STA  	OMODE
		LDA  	RPTR
		PHA	
		LDA  	CLASS
		PHA	
		LDA  	LIMIT
		PHA	
		LDA  	LIMIT+1
		PHA	
		LDA  	STAVAL
		PHA	
		LDA  	XCNT
		STA  	LIMIT
		LDA  	STAVAL+1
		PHA	
		LDA  	YCNT
		STA  	LIMIT+1
		LDA  	MAXVAL
		PHA	
		LDA  	MAXVAL+1
		PHA	
		LDA  	ZETTEN
		PHA	
		LDA  	KCNT
		PHA	
		LDA  	STUK
		PHA	
		LDA  	TOSTUK
		PHA	
		LDA  	OLDSV
		PHA	
		LDA  	SV
		STA  	OLDSV
		LDA  	IPTR
		STA  	SV
		LDA  	OLDTV
		PHA	
		LDA  	TV
		STA  	OLDTV
		LDA  	BPTR
		STA  	TV
		JSR  	SCAN0
		LDA  	TV
		STA  	BPTR
		AND  	#7
		STA  	TOX
		EOR  	BPTR
		STA  	TOY
		LDA  	OLDTV
		STA  	TV
		PLA	
		STA  	OLDTV
		LDA  	SV
		STA  	IPTR
		LDA  	OLDSV
		STA  	SV
		PLA	
		STA  	OLDSV
		PLA	
		STA  	TOSTUK
		PLA	
		STA  	STUK
		PLA	
		STA  	KCNT
		PLA	
		STA  	ZETTEN
		PLA	
		STA  	MAXVAL+1
		PLA	
		STA  	MAXVAL
		PLA	
		STA  	STAVAL+1
		PLA	
		STA  	STAVAL
		PLA	
		STA  	LIMIT+1
		PLA	
		STA  	LIMIT
		PLA	
		STA  	CLASS
		PLA	
		STA  	RPTR
		AND  	#$0F
		STA  	JPTR
		LDA  	OMODE
		STA  	MODE
		PLA	
		STA  	OMODE
		PLA	
		STA  	EXTRA
		PLA	
		STA  	ALARM
		PLA	
		STA  	AGRES
		PLA	
		STA  	LINE
		PLA	
		STA  	MVELD
		LDA  	DEKCNT
		SEC	
		SBC  	#64
		STA  	DEKCNT
		BCS  	WDK
		DEC  	DEKCNT+1
WDK 	JSR  	ONTDOE
		LDX  	IPTR
		LDY  	BPTR
		JSR  	UPDAT
		PLA	
		STA  	COST
		DEC  	DEPTH
		RTS
;
; Perform move from IPTR to BPTR of type MODE
;
DOEZET 	LDA  	MODE
		BPL  	DZ3
		AND  	#8
		BEQ  	ROK
EP 		LDA  	TV
		AND  	#$7F
		TAX	
		LDA  	#0
		STA  	BORD,X
		JMP  	DZ3
ROK 	JSR  	HOEK
		LDA  	BORD,X
		STA  	BORD,Y
		LDA  	#0
		STA  	BORD,X
DZ3 	LDX  	IPTR
		LDY  	BPTR
		JSR  	PT2
		BNE  	DZ1
		LDA  	BORD,X
		AND  	#$1F
		CPY  	#8
		BCC  	DZ2
		CPY  	#$38
		BCC  	DZ1
DZ2 	ORA  	#5
		AND  	#$EF
DZ1 	STA  	BORD,Y
		JSR  	KPT
		LDA  	#0
		STA  	BORD,X
WISSEL 	LDA  	KLEUR
		EOR  	#8
		STA  	KLEUR
		LDA  	#0
		SEC	
		SBC  	BONUS
		STA  	BONUS
		RTS	
;
; Take move in IPTR and BPTR back.
; Special case E.P. and castling
;
ONTDOE 	LDA  	MODE
		BPL  	OD1
		AND  	#8
		BEQ  	ONTROK
ONTEP 	LDA  	TV
		AND  	#$7F
		TAX	
		LDA  	STUK
		EOR  	#9
		STA  	BORD,X
		JMP  	OD1
ONTROK 	JSR  	HOEK
		LDA  	BORD,Y
		STA  	BORD,X
		LDA  	#0
		STA  	BORD,Y
OD1 	LDX  	BPTR
		LDY  	IPTR
		LDA  	TOSTUK
		STA  	BORD,X
		LDA  	STUK
		STA  	BORD,Y
		JSR  	KPT
		JMP  	WISSEL
HOEK 	LDA  	IPTR
		CLC	
		ADC  	BPTR
		LSR  	A
		TAY	
		SEC	
		SBC  	BPTR
		LSR  	A
		AND  	#7
		EOR  	BPTR
		AND  	#7
		EOR  	BPTR
		TAX
		RTS
;
; Calculate total situation in STAVAL
;
EVAL LDX #0
		STX 	SUM
		STX 	SUM+1
E1 		LDA 	BORD,X
		STX 	XSAV
		JSR 	WAARDE
		LDX 	XSAV
		LDA 	BORD,X
		AND 	#8
		CMP 	KLEUR
		BNE 	E2
		SEC	
		LDA 	SUM
		SBC 	STAVAL
		STA 	SUM
		LDA 	SUM+1
		SBC 	STAVAL+1
		JMP 	E3
E2 		CLC	
		LDA 	SUM
		ADC 	STAVAL
		STA 	SUM
		LDA 	SUM+1
		ADC 	STAVAL+1
E3 		STA 	SUM+1
		INX	
		CPX 	#64
		BNE 	E1
		LDX 	SUM
		LDY 	SUM+1
		RTS
;
; Test of filed has own pawn
;
PTST 	CLC
		ADC  	YCNT
PT0 	TAX
PTA 	LDA  	BORD,X
		AND	 	#8
		CMP 	KLEUR
		BNE 	PT1
PT2 	LDA  	BORD,X
PTB 	AND 	#$0F
		CMP 	#8
		BEQ 	PT1
		CMP 	#1
PT1 RTS
;
; STAT calculates statistical value of the move in IPTR and BPTR
; Value to STAVAL
;
STAT 	LDA		MODE
		BPL 	GST
		AND 	#8
		BEQ 	WROK
WEP 	LDA 	#1
		JMP 	GST2
WROK 	LDY 	#$FF
		LDA 	BPTR
		EOR 	#$10
		JSR 	PT0
		BNE 	WR0
		INY	
		INY	
WR0 	TXA	
		EOR 	#$18
		JSR 	PT0
		BNE 	WR1
		INY	
		INY	
		INY	
WR1 	INX	
		JSR 	PTA
		BNE 	WR2
		INY	
WR2 	DEX	
		DEX	
		JSR 	PTA
		BNE 	WR3
		INY	
		INY	
WR3 	TYA	
		STY 	TMP
		ASL 	A
		ASL 	A
		CLC	
		ADC 	TMP
		ASL 	A
		STA 	TMP
		LDA 	#0
		STA 	STAVAL+1
		JMP 	ST3
GST 	LDA 	 TOSTUK
GST2 	JSR 	WAARDE
		LDA 	STUK
		AND 	#7
		TAX	
		LDA 	#0
		CPX 	#6
		BNE 	ST0
		LDX 	EINDSP
		BEQ 	ST1A
		LDA 	BPTR
		JSR 	DIF
		STA 	TMP
		LDA 	IPTR
		JSR 	DIF
		SEC	
		SBC 	TMP
		ASL 	A
		ASL 	A
		JMP 	ST1
ST1A 	SEC	
		SBC 	#20
AST1 	JMP 	ST1
ST0 	CPX 	#4
		BCC 	ST2A
		BNE 	ST2E
		LDX 	TOSTUK
		BNE 	ST2F
		STA 	TMP
		LDA 	IPTR
		EOR 	BPTR
		AND 	#$20
		BEQ 	ST2C
		LDA 	KLEUR
		ASL 	A
		ASL 	A
		EOR 	BPTR
		AND 	#$20
		BEQ 	ST2D
		LDA 	#25
		BNE 	ST2C
ST2D 	LDA 	#$100-25
ST2C 	CLC	
		ADC 	TMP
		TAY	
		LDA 	IPTR
		AND 	#7
		TAX	
		TYA	
		SEC	
		SBC 	TOREN,X
		TAY	
		LDA 	BPTR
		AND 	#7
		TAX	
		TYA	
		CLC	
		ADC 	TOREN,X
		JMP 	ST2F
ST2E 	CPX 	#5
		BNE 	ST2F
		LDX 	NR
		CPX 	#8
		BCS 	ST2F
		SEC	
		SBC 	#15
ST2F 	JMP 	ST2
ST2A 	CPX 	#2
		BCS 	AST1
		LDX 	PANIK
		DEX	
		CPX 	DEPTH
		BNE 	NPB
		INC 	STAVAL+1
NPB 	CLC	
		ADC 	#15
		LDX 	EINDSP
		BEQ 	ESP
		CLC	
		ADC 	#30
ESP 	LDX 	KLEUR
		BEQ 	ZAZ
WAZ 	LDX 	 KP1
		LDY 	BORD,X
		BMI 	NKV
		LDX 	IPTR
		STA 	TMP
		LDA 	MARK,X
		AND 	#$0E
		BEQ 	NKV2
		BNE 	NKV3
ZAZ 	LDX 	KP2
		LDY 	BORD,X
		BMI 	NKV
		LDX 	IPTR
		STA 	TMP
		LDA 	MARK,X
		AND 	#$E0
		BEQ 	NKV2
NKV3 	LDA 	TMP
		SEC	
		SBC 	#30
NKV 	STA 	TMP
NKV2 	LDA 	IPTR
		AND 	#$38
		STA 	YCNT
		EOR 	IPTR
		STA 	XCNT
		LDA 	XCNT
		SEC	
		SBC 	#2
		BMI 	SP1
		JSR 	PTST
		BEQ 	SP2
SP1 	LDA 	TMP
		SEC	
		SBC 	#15
		STA 	TMP
SP2 	LDA 	XCNT
		CLC	
		ADC 	#2
		CMP 	#8
		BCS 	SP3
		JSR 	PTST
		BEQ 	SP4
SP3 	LDA 	TMP
		SEC	
		SBC 	#15
		STA 	TMP
SP4 	LDA 	BPTR
		SEC	
		SBC 	#8
		BMI 	PROM
		CMP 	IPTR
		BEQ 	SP5
		JSR 	PT0
		BNE 	SP5
		SEC	
		LDA 	TMP
		SBC 	#40
		STA 	TMP
SP5 	LDA 	BPTR
		CLC	
		ADC 	#8
		CMP 	#64
		BCS 	PROM
		CMP 	IPTR
		BEQ 	SP6
		JSR 	PT0
		BNE 	SP6
		SEC	
		LDA 	TMP
		SBC 	#40
		STA 	TMP
SP6 	LDA 	TMP
		JMP 	ST1
PROM 	LDA 	#7
		CLC	
		ADC 	STAVAL+1
		STA 	STAVAL+1
		LDA 	#0
ST1 	LDX 	 BPTR
		CLC	
		ADC 	POSVAL,X
		LDX 	IPTR
		SEC	
		SBC 	POSVAL,X
ST2 	STA 	TMP
		LDA 	OLDTV
		AND 	#$3F
		CMP 	IPTR
		BNE 	ST2B
		LDA 	STUK
		AND 	#7
		CMP 	#6
		BEQ 	ST2B
		CMP 	#3
		BCC 	ST2B
		LDA 	TMP
		SEC	
		SBC 	#15
		STA 	TMP
ST2B 	LDA 	KLEUR
		ASL 	A
		CLC	
		ADC 	BPTR
		SEC	
		SBC 	#8
		TAY	
		AND 	#$C0
		BNE 	ST3
		TYA	
		CMP 	IPTR
		BEQ 	ST3
		JSR 	PT0
		BNE 	ST3
		LDA 	TMP
		SEC	
		SBC 	#15
		STA 	TMP
ST3 	LDA 	TMP
		BPL 	ST4
		DEC 	STAVAL+1
ST4 	LDX 	TOSTUK
		CPX 	#2
		BCC 	ST5
		CPX 	#8
		BEQ 	ST5
		BIT 	BONUS
		BPL 	ST4A
		INC 	STAVAL+1
ST4A 	SBC 	BONUS
		BCS 	ST5
		DEC 	STAVAL+1
ST5 	STA 	STAVAL
		LDA 	DEPTH
		BNE 	S1
		LDA 	RANDOM
		CLC	
		ADC 	#$27
		STA 	RANDOM
		LSR 	A
		LSR 	A
		LSR 	A
		LSR 	A
		CLC	
		ADC 	STAVAL
		STA 	STAVAL
		BCC 	S1
		INC 	STAVAL+1
S1 		RTS
;
; determine value of piece in A with colour
;
WAARDE 	AND 	#$1F
		CMP 	#$0F
		PHP	
		AND 	#$0F
		CMP 	#8
		BNE 	W1
		LDA 	#1
W1 		AND 	#7
		ASL 	A
		TAX	
		LDA 	WTAB,X
		STA 	STAVAL
		LDA 	WTAB+1,X
		PLP	
		BCC 	W2
		LDA 	#2
W2 		STA 	STAVAL+1
		RTS
;
; Determine movability of pieces by counting number of legal moves
;
MTMOB 	LDA 	#(TZET&$FF)
		STA 	PROCES
		LDA 	#(TZET/256)
		STA 	PROCES+1
		JSR 	SCAN3
		LDA 	ZETTEN
		CLC	
		ADC 	MOB2
		ROR 	A
		STA 	MOB2
		RTS	
TZET 	INC 	ZETTEN
		RTS	
;
; Test move entered and set MODE
;
ZTST 	LDA 	IPTR
		CMP 	ZET
		BNE 	UNEQ
		LDA 	BPTR
		CMP 	ZET+1
		BNE 	UNEQ
		LDA 	MODE
		STA 	ZET+2
		INC 	OKFLG
UNEQ 	INC 	ZETTEN
		RTS
;		
; Count pawns, queens, and fast pieces
; Note postions of both kings
; Count number of pawns per line
;
KTEL 	LDY 	#63
		LDA 	#1
		STA 	KFLG
		LDA 	#0
		STA 	DFLG
		STA 	PFLG
		STA 	SDIF
		LDX 	#7
KT0 	STA 	TOREN,X
		DEX	
		BPL 	KT0
KT1 	LDA 	BORD,Y
		BEQ 	KT2
		AND 	#7
		CMP 	#6
		BNE 	KT4
		LDA 	BORD,Y
		JSR 	KPT
		JMP 	KT2
KT4 	CMP 	#2
		BEQ 	KT5
		BCS 	KT3
		INC 	PFLG
		TYA	
		AND 	#7
		TAX	
		LDA 	TOREN,X
		SEC	
		SBC 	#12
		STA 	TOREN,X
		JMP 	KT2
KT3 	LDX 	#0
		STX 	KFLG
		CMP 	#5
		BNE 	KT5
		LDX 	#1
		STX 	DFLG
KT5 	LDA 	BORD,Y
		AND 	#8
		CMP 	KLEUR
		BNE 	KT6
		DEC 	SDIF
		JMP 	KT2
KT6 	INC 	SDIF
KT2 	DEY	
		BPL 	KT1
		RTS
;
; Calculate type of distance between BPTR and LAST
;
DIF 	JSR 	SPLIT
		STX 	XCNT
		STY 	YCNT
		LDA 	LAST
		JSR 	SPLIT
		TXA	
		SEC	
		SBC 	XCNT
		JSR 	ABS
		STA 	XSAV
		TYA	
		SEC	
		SBC 	YCNT
		JSR 	ABS
		CMP 	XSAV
		BPL 	D1
		TAX	
		LDA 	XSAV
		STX 	XSAV
D1 		ASL 	A
		ASL 	A
		CLC	
		ADC 	XSAV
		RTS
;
; Split A into X and Y 
;
SPLIT 	PHA
		AND 	#7
		TAX
		PLA
		LSR 	A
		LSR 	A
		LSR 	A
		TAY
		RTS
;
; Calaculate absolute value of A
;
ABS 	CMP 	#0
		BPL 	AB1
		EOR 	#$FF
		CLC
		ADC 	#0
AB1 	RTS
;
; Print the string pointed at by X
; Note that OUTALL has to preserve X
;
P1 		JSR 	OUTALL 	; Print character to output
		INX
PRT 	LDA 	MES1,X
		BNE P1
		RTS
COMP 	INC  	ZETTEN
		RTS
;
; Check what the last move was
; if a higher rank piece is attcked the attacker is noted in AGRES
; and the attacked in ALARM, the direction of the attack in LINE
; The worth of the attacked piece goes to EXTRA
; If a lower piece is attacked we check if enough cover present
; If not we check the threat, MSB on of AGRES set to indicate cover helps
;
KIJK 	LDA 	TOSTUK
		BEQ 	K1
		AND 	#7
		CMP 	#6
		BEQ 	K2
		LDX 	JPTR
		LDA 	GRP,X
		CMP 	MOVDIR
		BEQ 	K1
		TSX	
		LDA 	$116,X
		CMP 	#(MSCHK/256)
		BEQ 	K2
		LDA 	$113,X
		LSR 	A
		BEQ 	K1A
		BCS 	K2
K1A 	LDA 	CLASS
		AND 	#4
		BNE 	K2
		LDX 	IPTR
		CPX 	TV
		BNE 	K1
K2 		LDA 	STUK
		AND 	#$0F
		TAX	
		LDA 	SCOD,X
		LDY 	BPTR
		AND 	MARK,Y
		BEQ 	K5
		LDA 	(DEKCNT),Y
		BMI 	K5
		BEQ 	K5
K5 		LDA 	TOSTUK
		BEQ 	K1
		JSR 	WAARDE
		STA 	TMP
		LDA 	STUK
		JSR 	WAARDE
		CMP 	 TMP
		LDA 	#0
		BCC 	K4
		LDY 	BPTR
		LDA 	(DEKCNT),Y
		BEQ 	K1
		BMI 	K1
		LDA 	#$80
K4 		LDX 	TMP
		CPX 	EXTRA
		BMI 	K1
		BEQ 	K1
K3 		STX 	EXTRA
		ORA 	IPTR
		STA 	AGRES
		LDX 	JPTR
		LDA 	XDIR,X
		CLC	
		ADC 	YDIR,X
		STA 	LINE
		LDX 	BPTR
		STX 	ALARM
K1 		RTS
;
; Keep in array MARK on which filed CHESS can be given by which piece.
; Evry bit in MARK is a piece
;
UPDAT 	LDA 	MARK,X
		AND 	#$EE
		BEQ 	UD1
		JMP 	WIS
UD1 	LDA 	MARK,Y
		AND 	#$EE
		BEQ 	UD2
		JMP 	MERK
UD2 	RTS	
WIS 	LDX 	#63
		LDA 	#0
WI1 	STA 	MARK,X
		DEX	
		BPL 	WI1
MERK 	LDY 	KP1
		LDA 	#1
		JSR 	PAARD
		LDY 	KP2
		LDA 	#$10
		JSR 	PAARD
		LDX 	#7
MK1 	LDY 	KP1
		LDA 	#2
		JSR 	LIJN
		LDY 	KP2
		LDA 	#$20
		JSR 	LIJN
		DEX	
		CPX 	#4
		BCS 	MK1
MK2 	LDY 	KP1
		LDA 	#4
		JSR 	LIJN
		LDY 	KP2
		LDA 	#$40
		JSR 	LIJN
		DEX	
		BPL 	MK2
		RTS
;
; Mark in array MARK the patterns of a Knight jumps
; Knight color is $10 or $01
;
PAARD 	STY 	TMP
		STA 	CODE
		LDY 	#7
PD0 	LDA 	TMP
		CLC	
		ADC 	RICHT+8,Y
		BMI 	PD2
		TAX	
		CMP 	#64
		BCS 	PD2
		EOR 	TMP
		AND 	#4
		BEQ 	PD1
		LDA 	TMP
		EOR 	RICHT+8,Y
		AND 	#4
		BNE 	PD2
PD1 	LDA 	MARK,X
		ORA 	CODE
		STA 	MARK,X
PD2 	DEY	
		BPL 	PD0
		RTS
;
; Scan a line to mark fields where CHESS is possible by 
; fast moving pieces
;
LIJN 	STA 	CODE
LY0 	TYA	
		STY 	TMP
		CLC	
		ADC 	RICHT,X
		BMI 	LY2
		TAY	
		CMP 	#64
		BCS 	LY2
		EOR 	TMP
		AND 	#4
		BEQ 	LY1
		LDA 	TMP
		EOR 	RICHT,X
		AND 	#4
		BNE 	LY2
LY1 	LDA 	MARK,Y
		ORA 	CODE
		STA 	MARK,Y
		LDA 	BORD,Y
		BEQ 	LY0
LY2 RTS
;
; Test if enemy piece on field
;
BUIT 	LDA  	BORD,X
		AND 	#8
		CMP  	KLEUR
		BEQ 	BT1
		LDA  	BORD,X
		AND 	#7
		CMP 	#2
		RTS
BT1 	CLC
		RTS
;
; Store positions Kings in KP1 (white) and KP2 (black)
;
KPT 	AND 	#$0F
		CMP 	#6
		BNE 	KPT1
		STY  	KP2
		JMP 	KPT2
KPT1 	CMP 	#$0E
		BNE 	KPT2
		STY  	KP1
KPT2 	RTS
;
; Change time of black and white so time of player are
; ETYD and MTYD.
; Usurpator II is not keeping time in seconds
;
WTYD 	LDX 	#3
		LDA 	MTYD
		CLC	
		ADC 	#(TPZ&$FF)
		STA 	MTYD
		BCC 	WT1
		INC 	MTYD+1
WT1 	SEI	
WTL 	LDA 	ETYD,X
		PHA	
		LDA 	ETYD+4,X
		STA 	ETYD,X
		PLA	
		STA 	ETYD+4,X
		DEX	
		BPL 	WTL
		CLI
		RTS
;
; Print status during the thinking
;
#IFDEF VT100
STATUS	JMP	VTSTAT			; VT100: show the thinking
#ELSE
STATUS 	JSR 	CRLF 				; new line
		LDA  	ZETTEN 
		JSR 	NUMA 				; Print 2 HEX
		JSR 	BLANK 				; Space
		LDA 	IPTR
		LDX 	BPTR
		JSR 	WRAX 				; Print 4 HEX
		JSR 	BLANK
		LDA 	MAXVAL+1
		LDX 	MAXVAL
		JSR 	WRAX
		JSR 	BLANK
		LDA 	MAXCOS
		JSR 	NUMA
		JSR 	BLANK
		LDA 	WORK+$2FF			; work area (FIX: was WORK)
		JSR 	NUMA
		RTS
#ENDIF
;
; Initialize variables in zeropage
;
INIT 	LDX 	#0
		CLD
		STX  	PASFLG
		STX  	DEPTH
		STX  	COST
		STX  	OMODE
		STX  	KFLG
		STX  	MVELD
		STX  	DREIG
		STX  	DEKCNT
		DEX	
		STX  	IPTR
		STX  	OLDSV
		STX  	BPTR
		STX  	OLDTV
		LDX  	#1
		STX  	NR
		LDX  	#9
		STX  	MAXDEP
		LDX  	#9
		STX  	MAXCOS
		LDX  	#8
		STX  	KLEUR
		LDX  	#(SCHAAK&$ff)
		STX  	LIMIT
		LDX  	#(SCHAAK/256)
		STX  	LIMIT+1
		LDX  	#64
		STX  	MOB
		STX  	MOB2
		LDX  	#(WORK/256)
		STX  	DEKCNT+1
		LDX  	#7
ILP 	LDA  	BEG,X
		ORA  	#$80
		STA  	BORD,X
		ORA  	#8
		STA  	BORD+$38,X
		LDA  	#$81
		STA  	BORD+8,X
		LDA  	#$88
		STA  	BORD+$30,X
		LDA  	#0
		STA  	BORD+$10,X
		STA  	BORD+$18,X
		STA  	BORD+$20,X
		STA  	BORD+$28,X
		STA  	ETYD,X
		DEX	
		BPL  	ILP
		LDX  	#7
		STX  	MTYD+1
		STX  	MTYD+5
#IFDEF VT100
		LDA	#$FF		; VT100: a new game, new screen
		STA	FIRST
#ENDIF
		CLI
		RTS
 
ETEXT 	= 	$ 

;
; KIM-1 addresses
;
OUTCH	= 	$1EA0			; out character to TTY, destroys X
GETCH	=	$1E5A			; get character from TTY destroys X
PRTBYT	=	$1E3B			; print A as two hex characters
;
; Free running counter
;
T1CL 	= 	$1744		; free running timer used for random number, $1704 is OK also
;
; KIM-1 MONITOR entry point
;
MONIT 	= 	$1C4F

; KIM-1 I/O routines

INALL		STX		IOSAVX
			JSR 	GETCH
			LDX		IOSAVX
			RTS
;
OUTALL		STX IOSAVX
			JSR OUTCH
			LDX IOSAVX
			RTS
;
CRLF		STX 	IOSAVX
			LDA		#$0D		
			JSR 	OUTCH
			LDA		#$0A
			JSR 	OUTCH
			LDX 	IOSAVX
			RTS
;
BLANK		LDA		#' '
			JSR		OUTALL
			RTS
;
;PRINT ACCU as to hex digits
;
NUMA		JSR PRTBYT
			RTS
;
; PRINT A (MSB) and X as 4 HEX
;
WRAX		JSR PRTBYT
			TXA
			JSR PRTBYT 
			RTS

PRIFLG		.BYTE 0
;


		.ORG $3300
;
;		
RANGE 	.BYTE 	0,   0, $FF, $11,   0, $FB, $21, $21,  0, 0, 0, 0, 0, 0, 0, $F7
		.BYTE 	0, $11,   0, $ED, $21, $21,  0,   0,   0, 0, 0, 0, 0, 0, 0, $E9
		.BYTE 	0,   0,   0,   0,   0,   0,  0,  $DF,  1, 1, 1, 1, 1, 1, 1,   1
		.BYTE 	0,   0,   0, $CF,   7,   7,  7,    7,  0, 0, 0, 0, 0, 0, 0, $C7
		.BYTE 	7,   7,   7,   7,   0,   0,  0,    0,  0, 0, 0, 0, 0, 0, 0, $BB
		.BYTE 	7,   7,   7,   7,   7,   7,  7,    7,  0, 0, 0, 0, 0, 0, 0, $A7
		.BYTE 	$41, 1, $41,   1,   1,   1,  1,    1,  0, 0, 0, 0, 0, 0, 0, $97
;
XDIR 	.BYTE 	1, 0, $FF,   0, 1, $FF, $FF,   1, 2,  1, $FF, $FE, $FE, $FF,   1,  2
YDIR 	.BYTE 	0, 8,   0, $F8, 8,   8, $F8, $F8, 8, 16,  16,   8, $F8, $F0, $F0, $F8
GRP 	.BYTE 	0, 1,   0,   1, 2,   3,   2,   3, 4,  4,   4,   4,   4,   4,   4,  4
PRICE 	.BYTE 	4, 3,   4,   0, 4,   0,   4,   0, 4,  0,   4,   0,   4,   0,   4,  0 
		.BYTE 	8, 0,   8,   0, 8,   0,   8,   0, 8,  0,   8,   0,   8,   0,   8,  0

WTAB 	.WORD 0, $100, $300, $300, $500, $900, SCHAAK,0

BEG 	.BYTE 4,   2,   3,   5,   6,   3,   2,   4
RICHT 	.BYTE 1,   8, $FF, $F8,   9,   7, $F7, $F9
		.BYTE 10, 17,  15,   6, $F6, $EF, $F1, $FA
SCOD 	.BYTE 0,   0,   1,   2,   4,   6,   0,   0
		.BYTE 0,   0, $10, $20, $40, $60,   0,   0
EDATA 	= * 

			.ORG	$33FA

     		.BYTE EZERO/256
      		.BYTE EZERO&$FF
      		.BYTE ETEXT/256;
			.BYTE ETEXT&$FF
			.BYTE EDATA/256
     		.BYTE EDATA&$FF
;
;
;
; FIX: the work area starts at WORK, nine levels of 64 bytes (DEKCNT),
; then NOTA, then TOREN, as in the book ($1400, $1640, $1680).
; WORK was $36FF here, so DEKCNT started at $3600 and TOREN ($3680)
; was overwritten by the counts of the second level of the search.
WORK	= 	$3400
NOTA	= 	WORK+576		; 9*64
TOREN 	= 	NOTA+64
;
;
;
#IFDEF VT100
;
;***********************************************************************
;
;  VT100 VERSION
;
;  Usurpator II on a VT100 terminal (80x24, dark squares in reverse
;  video) on the KIM-1 TTY port. The chess engine is unchanged; this
;  code replaces the input (INLEES), the thinking report (STATUS) and the
;  end of game messages.
;   - moves are typed as e2e4 and checked: only legal moves are played
;   - castling (e1g1), en passant and promotion (Q, R, B or N)
;   - check, checkmate and stalemate are shown for both sides
;   - Q-Chess style screen: board, last moves, the move being thought
;     about
;
;  Start at $2000 with the KIM-1 in TTY mode.
;  Memory: $0000-$01FF, $2000-$3FFF and $4000-$4FFF.
;
;  Keys (upper or lower case):
;    e2e4 RET  your move           BS   back one key
;    N  new game, you play white   S    swap sides, Usurpator moves
;    L  level 1-4                  R    redraw the screen
;    Q  quit to the KIM-1 monitor
;
;  The legality of a move is checked with the move generator of the
;  engine (SCAN2): two small PROCES routines collect the moves and look
;  for a capture of the king. The engine skips its attack bookkeeping
;  for the PROCES routines DENK and ZTST by comparing only the low byte
;  of PROCES, so the two routines are placed at addresses with the same
;  low bytes.
;
;***********************************************************************
;
VPTR    .EQU    $E0          ;text pointer, 2 bytes (not used by the engine)
MAXML   .EQU    120          ;room for this many moves in the list
;
;  screen layout
;
BCOL    .EQU    5            ;board: first column
BROW    .EQU    3            ;board: first row
PCOL    .EQU    52           ;panel: first column
VALX    .EQU    60           ;column of the values in the panel
ROWYOU  .EQU    6
ROWLAS  .EQU    9            ;row of "You"
ROWMOV  .EQU    12           ;row of "Move"
ROWTHK  .EQU    13           ;row of "Think"
ROWKEY  .EQU    15           ;row of "Key"
ROWST   .EQU    16           ;row of the status text
;
;----------------------------------------------------------------------
; the two PROCES routines for the move generator
;----------------------------------------------------------------------
;
        .ORG    $4000+(ZTST&$FF)
GENP    JMP     GENP1        ;collect the moves (like ZTST)
        .ORG    $4000+(DENK&$FF)
KPRC    JMP     KPRC1        ;king capture (like DENK)
;
        .ORG    $4100
;
;----------------------------------------------------------------------
; VTIN: replaces INLEES. Q-Chess style: draw the screen, then either
; let the engine move (ZET = $FF) or read a legal move of the player
; into ZET, ZET+1. The engine has made the last move (SV, TV)
;----------------------------------------------------------------------
;
VTIN    CLD
        LDA     FIRST        ;a new game (INIT sets FIRST)?
        BEQ     VI1
        JSR     VTINIT
        LDA     #$00
        STA     FIRST
        JSR     SCRINI
VI1     JSR     PROPAT       ;a promotion to R, B or N
        JSR     LASTMV       ;remember the last move
        LDA     KEEPST       ;a status text from VTERR
        STA     VSTAT
        LDA     #$00
        STA     KEEPST
        STA     ENTN
        STA     VMODE
        JSR     ENDCHK       ;can the side to move move?
        LDA     NLEGAL
        BNE     VI4
        LDA     #STPAT-STTAB ;no: stalemate
        LDX     INCHK
        BEQ     VI3
        LDA     #STWIN-STTAB ;or checkmate
        LDX     KLEUR
        CPX     PSIDE
        BNE     VI3
        LDA     #STLOS-STTAB
VI3     STA     VSTAT
        LDA     #$01
        STA     VMODE        ;game over
        BNE     VTMAIN
VI4     LDA     KLEUR        ;the engine to move?
        CMP     PSIDE
        BEQ     VI5
        JMP     THINK
VI5     LDA     INCHK
        BEQ     VTMAIN
        LDA     #STCHK-STTAB
        STA     VSTAT
;
;  the player's turn: keys
;
VTMAIN  JSR     SHOWB
        JSR     SHOWP
VMKEY   JSR     UPMOVE       ;the move being typed
        JSR     VKEY
        CMP     #'N'
        BNE     VM2
        JMP     NEWVT
VM2     CMP     #'R'
        BNE     VM3
        JSR     SCRINI
        JMP     VTMAIN
VM3     CMP     #'Q'
        BNE     VM4
        LDX     #SCLS-STRS
        JSR     PUTS
        JMP     MONIT
VM4     CMP     #'L'
        BNE     VM5
        LDX     LEVEL        ;next level, 1-4
        INX
        CPX     #$05
        BCC     VM4A
        LDX     #$01
VM4A    JSR     SETLEV
        JSR     SHOWP
        JMP     VMKEY
VM5     LDX     VMODE        ;game over: no more moves
        BEQ     VM6
        JMP     BADKEY
VM6     CMP     #'S'
        BNE     VM7
        LDA     PSIDE        ;swap sides
        EOR     #$08
        STA     PSIDE
        JSR     SCRINI
        JMP     THINK
VM7     CMP     #$0D
        BNE     VM8
        JMP     ENTER
VM8     JMP     INPUT
;
BADKEY  LDA     #$07         ;BEL
        JSR     COUT
        JMP     VMKEY
;
;----------------------------------------------------------------------
; THINK: let the engine move: ZET = $FF
;----------------------------------------------------------------------
;
THINK   JSR     SHOWB
        JSR     SHOWP
        LDA     #$00
        STA     SPIN
        STA     VSTAT
        JSR     SHOWST
        LDX     #SCUROF-STRS ;no cursor while thinking
        JSR     PUTS
        LDA     #$02
        STA     MOVPEN       ;the engine moves
        LDA     #$FF
        STA     ZET
        RTS                  ;back to ERLP
;
;----------------------------------------------------------------------
; NEWVT: a new game, the player has white
;----------------------------------------------------------------------
;
NEWVT   JMP     START        ;INIT sets FIRST
;
VTINIT  LDA     #$08         ;the player has white
        STA     PSIDE
        LDA     #$FF
        STA     LPF          ;no moves yet
        STA     LCF
        LDA     #$00
        STA     MOVPEN
        STA     PROTY
        STA     TFROM
        LDA     LEVEL
        BNE     VTI1
        LDA     #$02         ;start at level 2 (BUDGET 8)
        STA     LEVEL
VTI1    LDX     LEVEL
        JMP     SETLEV
;
;----------------------------------------------------------------------
; INPUT: the move is typed as e2e4 in ENTBUF, ENTN counts the keys
;----------------------------------------------------------------------
;
INPUT   CMP     #$08         ;BS
        BEQ     IN0
        CMP     #$5F         ;DEL (changed by VKEY)
        BEQ     IN0
        CMP     #$1B         ;ESC
        BNE     IN1
IN0     LDX     ENTN
        BEQ     IN9
        DEC     ENTN
        JMP     INOK
IN1     LDX     ENTN
        CPX     #$04         ;a whole move typed: start again
        BNE     IN2
        LDX     #$00
IN2     STA     TMPV
        TXA
        AND     #$01
        BNE     IN3
        LDA     TMPV         ;a letter A-H
        CMP     #'A'
        BCC     IN9
        CMP     #'I'
        BCS     IN9
        BCC     IN4
IN3     LDA     TMPV         ;a digit 1-8
        CMP     #'1'
        BCC     IN9
        CMP     #'9'
        BCS     IN9
IN4     STA     ENTBUF,X
        INX
        STX     ENTN
INOK    LDA     VSTAT       ;"not possible" goes away
        CMP     #STILL-STTAB
        BNE     INOK1
        LDA     #$00
        STA     VSTAT
        JSR     SHOWST
INOK1   JMP     VMKEY
IN9     JMP     BADKEY
;
;----------------------------------------------------------------------
; ENTER: RETURN, check the player's move and give it to the engine
;----------------------------------------------------------------------
;
ENTER   LDA     ENTN
        CMP     #$04
        BNE     IN9
        LDX     #$00         ;from square
        JSR     TYPSQ
        STA     TFROM
        LDX     #$02         ;to square
        JSR     TYPSQ
        STA     TTO
        LDX     #$00         ;in the list of legal moves?
EN1     CPX     MLN
        BCS     EN9
        LDA     MLF,X
        CMP     TFROM
        BNE     EN2
        LDA     MLT,X
        CMP     TTO
        BNE     EN2
        LDA     MLOK,X
        BNE     EN3
EN2     INX
        BNE     EN1
EN9     LDA     #STILL-STTAB ;not possible
        STA     VSTAT
        LDA     #$00
        STA     ENTN
        LDA     #$07
        JSR     COUT
        JMP     VTMAIN
EN3     LDA     #$00
        STA     PROTY
        LDY     TFROM        ;a pawn to the last rank?
        LDA     BORD,Y
        AND     #$07
        CMP     #$02
        BCS     EN5
        LDA     TTO
        CMP     #$08
        BCC     EN4
        CMP     #$38
        BCC     EN5
EN4     LDA     #STPRO-STTAB ;ask for the piece
        STA     VSTAT
        JSR     SHOWST
EN4A    JSR     VKEY
        LDX     #$03
EN4B    CMP     PROKEY,X
        BEQ     EN4C
        DEX
        BPL     EN4B
        LDA     #$07         ;not Q R B N: BEL
        JSR     COUT
        JMP     EN4A
EN4C    LDA     PROTYP,X     ;the engine makes a queen, the others
        STA     PROTY        ;are put on the board afterwards
        LDA     TTO
        STA     PROSQ
EN5     LDA     #$00
        STA     VSTAT
        JSR     SHOWST
        LDA     #$01
        STA     MOVPEN       ;the player moves
        LDA     TFROM
        STA     ZET
        LDA     TTO
        STA     ZET+1
        RTS                  ;back to ERLP, the engine checks it again
;
;  PROPAT: put the promoted piece on the board (the engine made a queen)
;
PROPAT  LDA     PROTY
        BEQ     PP2
        LDX     PROSQ
        LDA     BORD,X
        AND     #$08         ;the colour
        ORA     PROTY
        STA     BORD,X
        LDA     #$00
        STA     PROTY
PP2     RTS
;
;----------------------------------------------------------------------
; LASTMV: remember the move the engine just made (SV, TV), for the
; player or for the engine
;----------------------------------------------------------------------
;
LASTMV  LDA     MOVPEN
        BEQ     LM9
        LDX     #$00
        STX     MOVPEN
        LDY     TV
        CPY     #$FF
        BEQ     LM9
        CMP     #$01         ;the player's move?
        BEQ     LM1
        LDX     #$03         ;the engine's move
LM1     LDA     SV
        AND     #$7F
        STA     LPF,X
        TYA
        AND     #$7F
        STA     LPT,X
        TAY
        LDA     BORD,Y
        STA     LPP,X
LM9     RTS
;
;----------------------------------------------------------------------
; VTEND: the engine says the game is over (should not happen, the
; screen knows it first). VTERR: the engine refused the move
;----------------------------------------------------------------------
;
VTEND   LDX     #$FF
        TXS
        LDA     #STEND-STTAB
VTE1    STA     VSTAT
        LDA     #$01
        STA     VMODE
        LDA     #$00
        STA     MOVPEN
        JMP     VTMAIN
;
VTERR   LDX     #$FF
        TXS
        LDA     #$00
        STA     MOVPEN
        STA     PROTY
        LDA     #STILL-STTAB
        STA     KEEPST
        JMP     ERLP
;
;----------------------------------------------------------------------
; VTSTAT: replaces STATUS, the engine shows what it thinks about
;----------------------------------------------------------------------
;
VTSTAT  LDA     #ROWTHK
        JSR     VALPOS
        LDA     IPTR         ;the move it looks at
        JSR     SQOUT
        LDA     #'-'
        JSR     COUT
        LDA     BPTR
        JSR     SQOUT
        LDX     #TXBEST-STRS
        JSR     PUTS
        LDA     ZET          ;the best move so far
        CMP     #$40
        BCS     VS1
        JSR     SQOUT
        LDA     #'-'
        JSR     COUT
        LDA     ZET+1
        JSR     SQOUT
        JMP     VS2
VS1     LDX     #TXNONE-STRS
        JSR     PUTS
VS2     LDA     #ROWKEY      ;the spinner
        JSR     VALPOS
        INC     SPIN
        LDA     SPIN
        AND     #$03
        TAX
        LDA     SPINCH,X
        JMP     COUT
;
;----------------------------------------------------------------------
; THE RULES: the legal moves of the side to move (KLEUR)
;----------------------------------------------------------------------
;
;  ENDCHK: make the list MLF, MLT, MLM of the moves, mark the legal ones
;  in MLOK and count them in NLEGAL. INCHK: <> 0 when in check
;
ENDCHK  JSR     GENLST
        JSR     WISSEL       ;in check: the other side can take
        JSR     KCHK         ;the king
        STA     INCHK
        JSR     WISSEL
        LDA     #$00
        STA     NLEGAL
        STA     MLI
EC1     LDX     MLI
        CPX     MLN
        BCS     EC9
        JSR     TRYMV
        LDX     MLI
        STA     MLOK,X
        CLC
        ADC     NLEGAL
        STA     NLEGAL
        INC     MLI
        BNE     EC1
EC9     RTS
;
;  GENLST: all moves of KLEUR with the move generator of the engine
;
GENLST  LDA     #$00
        STA     MLN
        LDA     #(GENP&$FF)
        LDX     #(GENP/256)
;
;  SCANP: SCAN2 with PROCES = A, X for all pieces of KLEUR
;
SCANP   STA     PROCES
        STX     PROCES+1
        LDA     #$00
        STA     MVELD        ;start at the first square
        STA     EXTRA        ;castling allowed
        LDA     #$01         ;ZETTEN <> 0: no mate test in SCAN2
        STA     ZETTEN
        JMP     SCAN2
;
GENP1   LDX     MLN          ;PROCES: put the move in the list
        CPX     #MAXML
        BCS     GP1
        LDA     IPTR
        STA     MLF,X
        LDA     BPTR
        STA     MLT,X
        LDA     MODE
        STA     MLM,X
        INC     MLN
GP1     INC     ZETTEN
        RTS
;
;  KCHK: A = 1 when KLEUR can take a king
;
KCHK    LDA     #$00
        STA     KFND
        LDA     #(KPRC&$FF)
        LDX     #(KPRC/256)
        JSR     SCANP
        LDA     KFND
        RTS
;
KPRC1   LDA     TOSTUK       ;PROCES: a king on the to square?
        AND     #$07
        CMP     #$06
        BNE     KP1A
        LDA     #$01
        STA     KFND
KP1A    INC     ZETTEN
        RTS
;
;  TRYMV: is move X of the list legal? A = 1 when it is. The move is
;  made with DOEZET, the other side may not take the king, then it is
;  taken back with ONTDOE. Castling: not out of or through check
;
TRYMV   LDA     MLF,X
        STA     IPTR
        STA     SIPTR
        LDA     MLT,X
        STA     BPTR
        STA     SBPTR
        LDA     MLM,X
        STA     MODE
        STA     SMODE
        LDY     IPTR
        LDA     BORD,Y
        STA     STUK
        STA     SSTUK
        LDY     BPTR
        LDA     BORD,Y
        STA     TOSTUK
        STA     STOST
        LDA     MODE         ;castling?
        BPL     TM2
        AND     #$08
        BNE     TM2
        LDA     INCHK        ;not out of check
        BNE     TMNO
        LDA     IPTR         ;not through check: the king on the
        CLC                  ;square between
        ADC     BPTR
        LSR     A
        STA     TMID
        TAY
        LDA     SSTUK
        STA     BORD,Y
        LDY     SIPTR
        LDA     #$00
        STA     BORD,Y
        JSR     WISSEL
        JSR     KCHK
        PHA
        JSR     WISSEL
        LDY     TMID
        LDA     #$00
        STA     BORD,Y
        LDY     SIPTR
        LDA     SSTUK
        STA     BORD,Y
        PLA
        BNE     TMNO
        JSR     RESTMV       ;KCHK changed the move
TM2     JSR     DOEZET       ;make the move
        JSR     KCHK         ;can the other side take the king?
        STA     TMOK
        JSR     RESTMV
        JSR     ONTDOE       ;take the move back
        LDA     TMOK
        EOR     #$01
        RTS
TMNO    LDA     #$00
        RTS
;
;  RESTMV: the move of TRYMV back in IPTR, BPTR, MODE, STUK, TOSTUK
;  (the move generator changes them)
;
RESTMV  LDA     SIPTR
        STA     IPTR
        LDA     SBPTR
        STA     BPTR
        LDA     SMODE
        STA     MODE
        LDA     SSTUK
        STA     STUK
        LDA     STOST
        STA     TOSTUK
        RTS
;
;----------------------------------------------------------------------
; SETLEV: level X (1-4) gives BUDGET 6, 8, 10 or 12 (SPEED)
;----------------------------------------------------------------------
;
SETLEV  STX     LEVEL
        LDA     LEVBUD-1,X
        STA     SPEED+1
        RTS
;
;----------------------------------------------------------------------
; Squares: engine square = 8 * (8 - rank) + file, a8 = 0, h1 = 63
;----------------------------------------------------------------------
;
;  TYPSQ: the square typed at ENTBUF+X
;
TYPSQ   LDA     #'8'
        SEC
        SBC     ENTBUF+1,X   ;8 - rank
        ASL     A
        ASL     A
        ASL     A
        STA     TMPV
        LDA     ENTBUF,X     ;file
        SEC
        SBC     #'A'
        ORA     TMPV
        RTS
;
;  SQOUT: print square A, e.g. "e4"
;
SQOUT   PHA
        AND     #$07
        CLC
        ADC     #'a'
        JSR     COUT
        PLA
        LSR     A
        LSR     A
        LSR     A
        AND     #$07
        EOR     #$07
        CLC
        ADC     #'1'
        JMP     COUT
;
;----------------------------------------------------------------------
; THE SCREEN
;
;      a    b    c    d    e    f    g    h       USURPATOR II
;  8   BR   BN   BB   BQ   BK   BB   BN   BR  8   H.G. Muller
;   ..                                            KIM-1 VT100 version
;  1   WR   WN   WB   WQ   WK   WB   WN   WR  1   You   : White
;      a    b    c    d    e    f    g    h       Level : 3
;                                                 You   : Pawn   e2-e4
; Dark squares in reverse video (solid), the      I move: Pawn   e7-e5
; pieces as colour and letter (WP, BK), the
; player's side at the bottom                     Move  : 2
;                                                 Think : e7-e5 best d7-d5
;                                                 Key   > _
;                                                 status, help lines
;----------------------------------------------------------------------
;
;  SCRINI: clear the screen and draw everything that does not change
;
SCRINI  LDX     #SCLS-STRS
        JSR     PUTS
        JSR     PRTXT
        LDY     #$00         ;the second line of the squares
SI1     TYA
        ASL     A
        ADC     #BROW+1
        STA     CURY
        LDA     #BCOL
        STA     CURX
        JSR     GOTO
        LDA     #$00
        STA     IDX
SI2     TYA                  ;dark: row + column odd
        EOR     IDX
        AND     #$01
        STA     SQ
        BEQ     SI3
        LDX     #SREV-STRS   ;dark: reverse video
        JSR     PUTS
SI3     LDX     #$05         ;5 wide
SI4     JSR     SPACE
        DEX
        BNE     SI4
        LDA     SQ
        BEQ     SI5
        LDX     #SNORM-STRS  ;back to normal video
        JSR     PUTS
SI5     INC     IDX
        LDA     IDX
        CMP     #$08
        BNE     SI2
        INY
        CPY     #$08
        BNE     SI1
        LDA     #$FF         ;all squares must be drawn
        LDX     #$3F
SI6     STA     SHADOW,X
        DEX
        BPL     SI6
        JMP     LABELS
;
;  SHOWB: draw the squares that changed
;
SHOWB   LDY     #$3F
SB1     STY     IDX          ;screen square to engine square
        TYA
        LDX     PSIDE
        BNE     SB2
        EOR     #$3F         ;player black: h1 top left
SB2     TAX
        LDA     BORD,X
        BEQ     SB5
        PHA                  ;piece letter and colour
        AND     #$07
        TAX
        PLA
        AND     #$08         ;bit 3: white
        ASL     A
        ASL     A
        ASL     A
        ASL     A            ;bit 7: white
        ORA     PLET,X
SB5     LDY     IDX
        CMP     SHADOW,Y
        BEQ     SB6
        STA     SHADOW,Y
        STA     PIECE2
        JSR     DRAWSQ
        LDY     IDX
SB6     DEY
        BPL     SB1
        RTS
;
;  DRAWSQ: draw the first line of screen square IDX with PIECE2
;
DRAWSQ  LDA     IDX          ;row = BROW + 2 * row of squares
        LSR     A
        LSR     A
        LSR     A
        STA     SQ
        ASL     A
        ADC     #BROW
        STA     CURY
        LDA     IDX          ;column = BCOL + 5 * column
        AND     #$07
        STA     CURX
        ASL     A
        ASL     A
        ADC     CURX
        ADC     #BCOL
        STA     CURX
        JSR     GOTO
        LDA     IDX          ;dark: row + column odd
        EOR     SQ
        AND     #$01
        STA     TMPV    
        BEQ     DS0
        LDX     #SREV-STRS   ;dark: reverse video
        JSR     PUTS
DS0     JSR     SPACE
        JSR     SPACE
        LDA     PIECE2       ;empty?
        BEQ     DS4
        LDA     #'B'         ;colour: W or B
        BIT     PIECE2
        BPL     DS1
        LDA     #'W'
DS1     JSR     COUT
        LDA     PIECE2       ;piece letter
        AND     #$7F
        JSR     COUT
        JMP     DS5
DS4     JSR     SPACE
        JSR     SPACE
DS5     JSR     SPACE
        LDA     TMPV         ;back to normal video
        BEQ     DS6
        LDX     #SNORM-STRS
        JMP     PUTS
DS6     RTS
;
;  LABELS: file letters and rank digits, the colour of the player
;
LABELS  LDA     #BROW-1
        JSR     LB1
        LDA     #BROW+16
        JSR     LB1
        LDA     #BCOL-2
        JSR     LB4
        LDA     #BCOL+41
        JSR     LB4
        LDA     #ROWYOU
        JSR     VALPOS
        LDX     #$00
        LDA     PSIDE
        BNE     LB0
        LDX     #$05
LB0     LDY     #$05
LB01    LDA     COLTXT,X
        JSR     COUT
        INX
        DEY
        BNE     LB01
        RTS
LB1     STA     CURY
        LDA     #BCOL+2
        STA     CURX
        LDY     #$00
LB2     JSR     GOTO
        TYA
        LDX     PSIDE
        BNE     LB3
        EOR     #$07
LB3     CLC
        ADC     #'a'
        JSR     COUT
        LDA     CURX
        CLC
        ADC     #$05
        STA     CURX
        INY
        CPY     #$08
        BNE     LB2
        RTS
LB4     STA     CURX
        LDA     #BROW
        STA     CURY
        LDY     #$00
LB5     JSR     GOTO
        TYA
        LDX     PSIDE
        BEQ     LB6
        EOR     #$07
LB6     CLC
        ADC     #'1'
        JSR     COUT
        INC     CURY
        INC     CURY
        INY
        CPY     #$08
        BNE     LB5
        RTS
;
;  SHOWP: the panel
;
SHOWP   LDA     #ROWYOU+1    ;level
        JSR     VALPOS
        LDA     LEVEL
        ORA     #'0'
        JSR     COUT
        LDA     #ROWLAS      ;the player's last move
        JSR     VALPOS
        LDX     #$00
        JSR     SHOWMV
        LDA     #ROWLAS+1    ;the move of the engine
        JSR     VALPOS
        LDX     #$03
        JSR     SHOWMV
        LDA     #ROWMOV      ;move number: NR / 2
        JSR     VALPOS
        LDA     NR
        LSR     A
        JSR     DEC3
        JSR     SPACE
        LDA     #ROWTHK      ;clear "Think"
        JSR     VALPOS
        LDY     #19
SPC1     JSR     SPACE
        DEY
        BNE     SPC1
;
;  SHOWST: the status text
;
SHOWST  LDA     #PCOL
        STA     CURX
        LDA     #ROWST
        STA     CURY
        JSR     GOTO
        LDX     VSTAT
        LDY     #27          ;27 long
SST1     LDA     STTAB,X
        BEQ     SST2
        INX
        BNE     SST3
SST2     LDA     #' '
SST3     JSR     COUT
        DEY
        BNE     SST1
        RTS
;
;  SHOWMV: show move X (0 player, 3 engine) e.g. "Knight g1-f3"
;
SHOWMV  LDA     LPF,X
        BMI     SM3
        STX     TMPX
        LDA     LPP,X        ;piece name, 6 long
        AND     #$07
        TAX
        LDA     PNIDX,X
        TAX
        LDY     #$06
SM2     LDA     PNAME,X
        JSR     COUT
        INX
        DEY
        BNE     SM2
        JSR     SPACE
        LDX     TMPX
        LDA     LPF,X
        JSR     SQOUT
        LDA     #'-'
        JSR     COUT
        LDX     TMPX
        LDA     LPT,X
        JSR     SQOUT
        JMP     SPACE
SM3     LDY     #13          ;no move: spaces
SM4     JSR     SPACE
        DEY
        BNE     SM4
        RTS
;
;  UPMOVE: show the move being typed at "You"
;
UPMOVE  LDA     ENTN
        BNE     UM0
        LDA     TYPED        ;all keys gone: the last move again
        BEQ     UM4
        LDA     #$00
        STA     TYPED
        LDA     #ROWLAS
        JSR     VALPOS
        LDX     #$00
        JMP     SHOWMV
UM0     STA     TYPED
        LDA     #ROWLAS
        JSR     VALPOS
        LDX     #13
UM1     JSR     SPACE
        DEX
        BNE     UM1
        LDA     #ROWLAS
        JSR     VALPOS
        LDY     #$00
UM2     CPY     ENTN
        BEQ     UM4
        LDA     ENTBUF,Y
        ORA     #$20         ;lower case
        JSR     COUT
        CPY     #$01
        BNE     UM3
        LDA     #'-'
        JSR     COUT
UM3     INY
        BNE     UM2
UM4     RTS
;
;  VALPOS: cursor to the value in row A of the panel, keeps X and Y
;
VALPOS  STA     CURY
        LDA     #VALX
        STA     CURX
        JMP     GOTO
;
;  VKEY: wait for a key at the key prompt (the KIM-1 echoes it),
;  lower case to upper case
;
VKEY    LDA     #ROWKEY
        JSR     VALPOS
        JSR     SPACE
        JSR     GOTO
        LDX     #SCURON-STRS
        JSR     PUTS
        JSR     GETCH
        AND     #$7F
        CMP     #'a'
        BCC     VK1
        AND     #$DF
VK1     RTS
;
;  GOTO: cursor to CURX, CURY: ESC [ row ; col H. Keeps X and Y
;
GOTO    STX     SAVX
        LDA     #$1B
        JSR     COUT
        LDA     #'['
        JSR     COUT
        LDA     CURY
        JSR     DECOUT
        LDA     #$3B         ;";"
        JSR     COUT
        LDA     CURX
        JSR     DECOUT
        LDA     #'H'
        JSR     COUT
        LDX     SAVX
        RTS
;
;  DEC3: print A (0-199) in decimal, changes X
;
DEC3    CMP     #100
        BCC     DECOUT
        SBC     #100
        PHA
        LDA     #'1'
        JSR     COUT
        PLA
        LDX     #$2F         ;two digits, also a leading 0
        SEC
DEC3A   INX
        SBC     #10
        BCS     DEC3A
        ADC     #$3A
        PHA
        TXA
        JSR     COUT
        PLA
        JMP     COUT
;
;  DECOUT: print A (0-99) in decimal, changes X
;
DECOUT  LDX     #$2F
        SEC
DEC1    INX
        SBC     #10
        BCS     DEC1
        ADC     #$3A
        PHA
        TXA
        CMP     #'0'
        BEQ     DEC2
        JSR     COUT
DEC2    PLA
;
;  COUT: print A with OUTCH, keeps A, X and Y
;
COUT    PHA
        STX     IOX
        STY     IOY
        JSR     OUTCH
        LDX     IOX
        LDY     IOY
        PLA
        RTS
;
SPACE   LDA     #' '
        JMP     COUT
;
;  PUTS: print the string at STRS+X up to $00, changes X
;
PUTS    LDA     STRS,X
        BEQ     PUTS1
        JSR     COUT
        INX
        BNE     PUTS
PUTS1   RTS
;
;  PRTXT: print the texts: column, row, text, $00 ... $FF
;
PRTXT   LDA     #TEXTS&$FF
        STA     VPTR
        LDA     #TEXTS/256
        STA     VPTR+1
        LDY     #$00
PTX1     LDA     (VPTR),Y
        BMI     PTX4
        STA     CURX
        JSR     INCPTR
        LDA     (VPTR),Y
        STA     CURY
        JSR     INCPTR
        JSR     GOTO
PTX2     LDA     (VPTR),Y
        BEQ     PTX3
        JSR     COUT
        JSR     INCPTR
        JMP     PTX2
PTX3     JSR     INCPTR
        JMP     PTX1
PTX4     RTS
INCPTR  INC     VPTR
        BNE     INCP1
        INC     VPTR+1
INCP1   RTS
;
;----------------------------------------------------------------------
; TABLES
;----------------------------------------------------------------------
;
PROKEY  .TEXT   "QRBN"
PROTYP  .BYTE   $05,$04,$03,$02 ;engine piece types
PLET    .TEXT   "PPNBRQK?"   ;letter of piece type 0-7
PNIDX   .BYTE   0,0,6,12,18,24,30,0 ;piece type to name
PNAME   .TEXT   "Pawn  "
        .TEXT   "Knight"
        .TEXT   "Bishop"
        .TEXT   "Rook  "
        .TEXT   "Queen "
        .TEXT   "King  "
COLTXT  .TEXT   "WhiteBlack"
SPINCH  .BYTE   $7C,$2F,$2D,$5C
LEVBUD  .BYTE   6,8,10,12    ;BUDGET of level 1-4
;
;  status texts
;
STTAB   .BYTE   0
STCHK   .TEXT   "Check"
        .BYTE   0
STLOS   .TEXT   "Checkmate, Usurpator wins"
        .BYTE   0
STWIN   .TEXT   "Checkmate, you win"
        .BYTE   0
STPAT   .TEXT   "Stalemate, a draw"
        .BYTE   0
STILL   .TEXT   "Move not possible"
        .BYTE   0
STPRO   .TEXT   "Promote to Q, R, B or N"
        .BYTE   0
STEND   .TEXT   "Game over"
        .BYTE   0
;
;  VT100 sequences
;
STRS
SCLS    .BYTE   $1B
        .TEXT   "[0m"
        .BYTE   $1B
        .TEXT   "[2J"
        .BYTE   0
SREV    .BYTE   $1B
        .TEXT   "[7m"
        .BYTE   0
SNORM   .BYTE   $1B
        .TEXT   "[0m"
        .BYTE   0
SCUROF  .BYTE   $1B
        .TEXT   "[?25l"
        .BYTE   0
SCURON  .BYTE   $1B
        .TEXT   "[?25h"
        .BYTE   0
TXBEST  .TEXT   "  best "
        .BYTE   0
TXNONE  .TEXT   "     "
        .BYTE   0
;
;  screen texts: column, row, text, $00 ... $FF
;
TEXTS   .BYTE   PCOL,2
        .TEXT   "USURPATOR II, H.G. Muller"
        .BYTE   0
        .BYTE   PCOL,3
        .TEXT   "KIM-1 VT100 version"
        .BYTE   0
        .BYTE   PCOL,ROWYOU
        .TEXT   "You   :"
        .BYTE   0
        .BYTE   PCOL,ROWYOU+1
        .TEXT   "Level :"
        .BYTE   0
        .BYTE   PCOL,ROWLAS
        .TEXT   "You   :"
        .BYTE   0
        .BYTE   PCOL,ROWLAS+1
        .TEXT   "I move:"
        .BYTE   0
        .BYTE   PCOL,ROWMOV
        .TEXT   "Move  :"
        .BYTE   0
        .BYTE   PCOL,ROWTHK
        .TEXT   "Think :"
        .BYTE   0
        .BYTE   PCOL,ROWKEY
        .TEXT   "Key   >"
        .BYTE   0
        .BYTE   PCOL,18
        .TEXT   "e2e4 RET  your move"
        .BYTE   0
        .BYTE   PCOL,19
        .TEXT   "BS        back one key"
        .BYTE   0
        .BYTE   PCOL,20
        .TEXT   "N         new game"
        .BYTE   0
        .BYTE   PCOL,21
        .TEXT   "S         swap sides"
        .BYTE   0
        .BYTE   PCOL,22
        .TEXT   "L         level 1-4"
        .BYTE   0
        .BYTE   PCOL,23
        .TEXT   "R redraw  Q quit"
        .BYTE   0
        .BYTE   $FF
;
;----------------------------------------------------------------------
; VARIABLES (FIRST must be <> 0 at the start: it is in the binary)
;----------------------------------------------------------------------
;
FIRST   .BYTE   $FF          ;<> 0: a new game, draw a new screen
KEEPST  .BYTE   0            ;status text for the next VTIN
LEVEL   .BYTE   0            ;level 1-4, 0: not set yet
PSIDE   .BYTE   $08          ;the player's colour, $08 white, $00 black
LPF     .BYTE   $FF          ;the player's last move: from, to, piece
LPT     .BYTE   0
LPP     .BYTE   0
LCF     .BYTE   $FF          ;the engine's last move
LCT     .BYTE   0
LCP     .BYTE   0
MOVPEN  .BYTE   0            ;1 player, 2 engine has moved
PROTY   .BYTE   0            ;promotion: piece type (0: queen/none)
PROSQ   .BYTE   0            ;promotion square
VMODE   .BLOCK  1            ;0 play, 1 game over
VSTAT  .BLOCK  1            ;status text, see STTAB
ENTN    .BLOCK  1            ;keys typed
ENTBUF  .BLOCK  4            ;the move typed
TYPED   .BLOCK  1            ;<> 0: a move is being typed
TFROM   .BLOCK  1            ;the typed move
TTO     .BLOCK  1
INCHK   .BLOCK  1            ;<> 0: the side to move is in check
NLEGAL  .BLOCK  1            ;number of legal moves
MLN     .BLOCK  1            ;number of moves in the list
MLI     .BLOCK  1
KFND    .BLOCK  1            ;KCHK: a king can be taken
TMOK    .BLOCK  1
TMID    .BLOCK  1
SIPTR   .BLOCK  1            ;TRYMV: the move
SBPTR   .BLOCK  1
SMODE   .BLOCK  1
SSTUK   .BLOCK  1
STOST   .BLOCK  1
TMPV    .BLOCK  1
TMPX    .BLOCK  1
IDX     .BLOCK  1
SQ      .BLOCK  1
PIECE2  .BLOCK  1
CURX    .BLOCK  1
CURY    .BLOCK  1
SAVX    .BLOCK  1
IOX     .BLOCK  1
IOY     .BLOCK  1
SPIN    .BLOCK  1
MLF     .BLOCK  MAXML        ;the moves: from
MLT     .BLOCK  MAXML        ;to
MLM     .BLOCK  MAXML        ;MODE
MLOK    .BLOCK  MAXML        ;1: legal
SHADOW  .BLOCK  64           ;what is on each screen square
#ENDIF
;
 .end
