# Gem Swap (Play)

Match-3 on an 8x8 board with a goal and a move limit. Swap neighbours by dragging or by
tapping both; a swap that makes no match goes back and costs nothing.

**Goals**, taking turns by level and combined in pairs from World 5:

- clear a number of gems of one or two colours,
- break every ice tile (a match on the tile breaks it),
- bring acorns to the bottom row.

A match of four or more leaves a **burst gem**, which also clears the eight around it. A
board without any move left mixes itself. Start boards never hold a match and always have a
move.

**Move limits** are measured, not guessed: `GemBot`, a simple player that takes the swap that
helps most right now, plays every new level five times while it is generated (about 6 ms). The
limit is 1.4 times the moves it needs on average at the start and 0.78 times at the end. The tests
let a stronger bot, which looks two swaps ahead, play all 200 levels and 50 Hard ones: it wins
about 95% of its games in the first Worlds and 80% in the last ones, and no level is hopeless.

**Difficulty mapping** (`tier` = difficulty × 29): goals are combined from tier 15, six gem colours
from 18, three acorns from 15; the amounts follow the difficulty (24 to 45 gems of a colour, 12 to
32 ice tiles).

**Modifiers:** upside down (gems fall upwards), swift (12% fewer moves), fog, sharp, time bonus.

**Stars:** 3 with a quarter of the moves left, 2 with a tenth, 1 for reaching the goal.

**Variety:** neighbouring levels never share a style (`LevelConfig.vary`): ice lies in eight fields
(`IceField`: patches, frame, diamond, columns, rows, checker, floor, cross).
