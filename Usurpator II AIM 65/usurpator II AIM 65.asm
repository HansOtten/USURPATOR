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
; Target is AIM 65
; Hans Otten, March 2025
;
;    ***********************************
;    *       USURPATOR II              *
;    * CHESS  PROGRAM FOR THE 6502     *
;    * Author: H.G. MULLER             *
;    * COPYRIGHT 1983                  * 
;    ***********************************
;
; The program starts at $0200 and asks for input.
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
; Also adapt the instructions at $213

; Program takes all memory 0200-1400 - 16FF
; zeropage for all variables to $DB
; Page 1 for stack
; During the thinking the program uses RAM memory from end of program ($1400) to $1690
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
; I/O routines AIM 65
;
INALL 	= 	$E993 		;INPUT 1 CHAR (IN ACC)
OUTALL 	= 	$E97A 		;PRINT 1 CHAR (UIT ACC), preserves X
CRLF 	= 	$EA13 		;PRINT CR+LF
MONIT 	= 	$E1A1 		;back to monitor
BLANK 	= 	$E83E 		;PRINT 1 blank
NUMA 	= 	$EA46 		;PRINT ACCU as to hex digits
WRAX 	= 	$EA42 		;PRINT A (MSB) and X as 4 HEX
;
; VIA
;
VIA 	= 	$A000
T1CL 	= 	VIA+4		; free running timer used for random number
;ACR 	= 	VIA+11
;IFR 	= 	VIA+13
;IER 	= 	VIA+14
;
; Printer
;
PRIFLG 	= 	$A411 		;PRINTER FLAG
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
EZERO 	= 	MFLG+1
;
		.ORG $12C0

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
	.ORG $0200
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
		JSR 	CRLF 			; new line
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
		JSR 	CRLF 			; new line
		LDA  	NR
		LSR 	A
		JSR 	NUMA 			; print number of move
		JSR 	BLANK 			; print space
		JSR		PZET
		JSR 	BLANK 			; print space
BACK 	JMP 	LOOP
;
; Read a move from keyboard
; If RETURN pressed then return $FF
; else read move and place in ZET and ZET+1
;
INLEES 	JSR 	INALL 			; read first character
		CMP 	#$0D
		BNE 	ILS1
		LDA 	#$FF
		STA  	ZET
		RTS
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
		JSR 	CRLF 			; new line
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
M3 		JSR 	PRT
		JMP 	MONIT 		; return to monitor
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
ERR 	LDX 	#MES3-MES1
		JSR 	PRT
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
		LDA 	WORK				; work area
		JSR 	NUMA
		RTS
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
		CLI
		RTS
 
ETEXT 	= 	$ 

		.ORG $1300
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
;
;
;
			.ORG	$13FA

     		.BYTE EZERO/256
      		.BYTE EZERO&$FF
      		.BYTE ETEXT/256;
			.BYTE ETEXT&$FF
			.BYTE EDATA/256
     		.BYTE EDATA&$FF
;
;
;
TOREN 	= $ + 576 + $40
WORK	= $ + $2FF
;
;
;
 .end
