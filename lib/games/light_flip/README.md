# Light Flip (Play)

Tapping a tile toggles it and its four orthogonal neighbours. Clear the board
(every light off) to finish. No fail state, no timer pressure.

**Generation:** start from the solved (all off) board and press `k` distinct
random cells, so every level is solvable by construction. The optimal press
count ("PAR") is computed by `LightFlipSolver`: GF(2) Gaussian elimination on
bitmasks, then the minimum-weight solution over the (≤ 16-element) null space.
The generator prefers scrambles whose optimum equals `k`.

**Difficulty curve:** 3x3 (levels 1–2, 2→4 presses), 4x4 (3–12, 3→6),
5x5 (13–24, 5→9), 6x6 (25–30, 7→11).

**Stars:** moves ≤ par → 3, ≤ par + max(3, par / 2) → 2, otherwise 1.

**Difficulty mapping:** `tier` (difficulty × 29) stands for the level numbers above; past the last
World 6x6 boards take up to 14 presses. The par is the exact optimum on every level, so three
stars always ask for a perfect solution.

**Modifiers:** reverse (a tap flips the four corners instead of the sides; the solver works with
the same pattern), fog, sway, sharp, time bonus.

**Variety:** neighbouring levels never share a style (`LevelConfig.vary`): six board outlines
(`FlipBoard`: whole, corners off, window, notches, slant, waist) from 4x4 on, and five ways to lay
out the scramble (`FlipScramble`). 3x3 scrambles are dealt from a shuffled pack, so none repeats
early. The 4x4 band takes 4 to 6 presses.
