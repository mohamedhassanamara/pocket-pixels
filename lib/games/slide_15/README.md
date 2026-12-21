# Slide 15 (Play)

Classic sliding-tile puzzle. Tap any tile in the gap's row or column to slide
it (and the tiles between) towards the gap, or swipe to slide the neighbour.
Each tile moved counts as one move. No fail state.

**Generation:** start from the solved board and apply random legal moves
(never undoing the previous one), so every level is solvable by construction.
Extra moves are added if the walk happens to end solved.

**Difficulty curve:** 3x3 (levels 1–8, 8→26 scramble moves), 4x4 (9–20,
20→46), 5x5 (21–30, 28→56). Levels 6–8, 15–20 and 26–30 show one of four
original 24x24 pictures (sliced into tiles; padded to 25x25 for 5x5) with a
small number in each tile's corner; a thumbnail shows the target.

**Stars:** moves ≤ 1.5 × scramble + 10 → 3 ("GOAL"), ≤ 3 × scramble + 20 → 2,
otherwise 1.
