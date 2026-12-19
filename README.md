# USURPATOR
Usurpator II for AIM 65 and KIM-1 TTYT, and a  VT100 version

Chess Program USURPATOR II

As published in the book Computerschaak 1983 HG Muller Wolfkamp Uitgeverij
See the book for the original listing.

Translated to English (based upon the book and an anonymous CW Moser assembler formatted source)
to standard 6502 assembler (TASM32).
```
   ***********************************
   *       USURPATOR II              *
   * CHESS  PROGRAM FOR THE 6502     *
   * Author: H.G. MULLER             *
   * COPYRIGHT 1983                  * 
   ***********************************
```
Assember source and KIM-1 adaptations Hans Otten, March 2025

The program starts at KIM-1 $2000, AIM 65 $0200 and is ready for input.
A move is entered as begin-endfield, for example E2E4 (no RETURN!)
The move is checked for legality and if yes, performed.
A '?' is typed when an error is found.

The computer will perform a move if your press Return.
The computer will now type all kind of information.

Remove STATUS if not wanted.
When the thinking has finished the number of the move and 
the move is printed.

Two versions are included in the folders:

- The AIM 65 as published in the book. Start at $0200. Source included.
- Version adapted to KIM-1. Start at $2000. Source included.

The AIM 65 is checked against the Motorola S-record dump in the book, 
the assembled version result "Usurpator II AIM 65.srec" is identical.

https://home.hccnet.nl/h.g.muller/chess.html.
https://www.chessprogramming.org/Harm_Geert_Muller

![screenshot](SCREENSHOT.png)
