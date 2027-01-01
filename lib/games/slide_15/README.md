# Slide 15 (Play)

Classic sliding-tile puzzle. Tap any tile in the gap's row or column to slide
it (and the tiles between) towards the gap, or swipe to slide the neighbour.
Each tile moved counts as one move. No fail state.

**Generation:** start from the solved board and apply random legal moves
(never undoing the previous one), so every level is solvable by construction.
Extra moves are added if the walk happens to end solved.

**Difficulty curve:** 3x3 (levels 1–8, 12→26 scramble moves), 4x4 (9–20,
20→46), 5x5 (21–30, 28→56). Levels 6–8, 15–20 and 26–30 show one of four
original 24x24 pictures (sliced into tiles; padded to 25x25 for 5x5) with a
small number in each tile's corner; a thumbnail shows the target.

**Stars:** moves ≤ 1.5 × scramble + 10 → 3 ("GOAL"), ≤ 3 × scramble + 20 → 2,
otherwise 1.

**Difficulty mapping:** `tier` (difficulty × 29) stands for the level numbers above; past the last
World the scramble grows on to 73 moves. The move limits shrink to 70% at the end, which asks for
planning instead of trial and error.

**Modifiers:** reverse (sort from the highest number down, always with numbers), fog, sharp, time
bonus, negative.

**Variety:** neighbouring levels never share a style (`LevelConfig.vary`): five faces take turns
(`SlideFace`): row by row, column by column, along a snake, in a spiral to the middle, or a picture.
A small map under the board shows the way the numbers run. These replace the fixed picture levels
named above; the first levels stay row by row.
