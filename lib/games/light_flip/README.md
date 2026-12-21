# Light Flip (Play)

Tapping a tile toggles it and its four orthogonal neighbours. Clear the board
(every light off) to finish. No fail state, no timer pressure.

**Generation:** start from the solved (all off) board and press `k` distinct
random cells, so every level is solvable by construction. The optimal press
count ("PAR") is computed by `LightFlipSolver`: GF(2) Gaussian elimination on
bitmasks, then the minimum-weight solution over the (≤ 16-element) null space.
The generator prefers scrambles whose optimum equals `k`.

**Difficulty curve:** 3x3 (levels 1–5, 2→4 presses), 4x4 (6–12, 3→6),
5x5 (13–24, 5→9), 6x6 (25–30, 7→11).

**Stars:** moves ≤ par → 3, ≤ par + max(3, par / 2) → 2, otherwise 1.
