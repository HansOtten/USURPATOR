# Usurpator II VT100: how to play

Usurpator II by H.G. Muller (*Computerschaak*, Wolfkamp 1983), KIM-1 version with a VT100 screen.

![screenshot](USURPATORVTscreen.png)

## Setup

- KIM-1 with RAM at `$0000–$01FF`, `$2000–$3FFF` and `$4000–$4CFF`, and a VT100 terminal (80×24) on the TTY port.
- Load `USURPATORVT.pap` and start at **`$2000`**, with the KIM-1 in TTY mode.

## Playing

- You start as White; your side is at the bottom. Dark squares are solid (reverse video), and each piece shows its colour and letter, e.g. WP or BK.
- Type your move as from-square and to-square, then Return: `e2e4` ↵. Upper or lower case both work.
- Backspace removes the last key.
- An illegal move gives a beep and "Move not possible". Just type the move again.
- After your move Usurpator thinks. `Think` shows the move it is looking at and its best move so far, and a spinner turns at `Key >`.

## Special moves

- **Castling:** type only the king's move, e.g. `e1g1` or `e1c1`. The rook moves by itself.
- **En passant:** type the pawn's diagonal move, e.g. `e5d6`. The captured pawn is removed.
- **Promotion:** type the move to the last rank, then **Q**, **R**, **B** or **N** when asked. Usurpator itself always takes a queen.

## Keys

| Key | Action |
|-----|--------|
| `N` | New game, you play White |
| `S` | Swap sides: Usurpator takes the side to move and moves |
| `L` | Level 1–4 |
| `R` | Redraw the screen |
| `Q` | Quit to the KIM-1 monitor |

## Levels

The level sets BUDGET, the thinking budget of the engine (at a 1 MHz KIM-1):

| Level | BUDGET | Time per move |
|-------|--------|---------------|
| 1 | 6 | seconds, up to about 2 minutes |
| 2 | 8 | up to a few minutes (default) |
| 3 | 10 | up to 20 minutes or more (the book's setting) |
| 4 | 12 | up to 40 minutes or more |

Odd BUDGET values play the same as the even value below them.

## Panel

- Your colour and the level.
- Your last move and Usurpator's last move.
- The move number.
- Status lines: Check, "Checkmate, you win", "Checkmate, Usurpator wins", "Stalemate, a draw".
