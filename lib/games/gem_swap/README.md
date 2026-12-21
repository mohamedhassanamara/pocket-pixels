# Gem Swap (Play)

Match-3 on an 8x8 board with a goal and a move limit. Swap neighbours by dragging or by
tapping both; a swap that makes no match goes back and costs nothing.

**Goals**, taking turns by level and combined in pairs from level 16:

- clear a number of gems of one or two colours,
- break every ice tile (a match on the tile breaks it),
- bring acorns to the bottom row.

A match of four or more leaves a **burst gem**, which also clears the eight around it. A
board without any move left mixes itself. Start boards never hold a match and always have a
move.

**Move limits** are measured, not guessed: a bot that looks two swaps ahead plays each level
150 times, and `moveTable` holds what it needs in 92% (level 1) to 68% (level 30) of tries.
`gem_swap_test.dart` fails if a change to the generator makes a level too hard; then measure
again by playing with 120 moves and taking the same percentiles.

**Stars:** 3 with a quarter of the moves left, 2 with a tenth, 1 for reaching the goal.
