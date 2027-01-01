# Block Drop (Play)

Falling four-cell blocks land on a 10x20 board. Fill a whole row to clear it;
if a new block can't enter the board you top out and the level fails.

- Controls: tap the left / right third to move, the middle to rotate,
  drag sideways to slide one column per 12 px, swipe down (or DROP) to slam.
  Bottom buttons: `<` `>` `ROT` `DROP`.
- Rules (`block_drop_logic.dart`, pure Dart): seven shapes rotated clockwise
  inside their square grid, simple wall kicks (0, -1, +1, -2, +2 columns, then
  up one row), seeded 7-bag randomiser, 0.45 s lock delay, line clears flash
  for 0.24 s before the stack collapses.
- Missions take turns: "clear N lines" (three of five levels), "survive N seconds" and "dig out N
  rows", where the board starts with grey junk rows that all have to go. Line and dig missions fail
  after 4:30, so a level is always under 5 minutes.
- Stars: line missions by time (<= 7 s per line = 3, <= 12 s = 2), dig missions the same way with 10
  and 18 s per row, 25% less by World 10; survive missions by lines cleared (target/10 = 3,
  target/20 = 2).
- Endless: gravity speeds up 15% every 10 lines (min 0.1 s/row); score is
  100/300/500/800 per 1-4 lines plus drop points. Stars at 20 / 40 lines.

**Difficulty mapping:** gravity 0.75 to 0.18 s per row (at least 0.11), lines 4 to 20 (at most 28),
survival 40 to 120 s (at most 180), junk rows to dig out 3 to 8 (at most 10) with a gap two cells
wide that wanders more and more, 0 to 7 junk rows under the other missions.

**Modifiers:** upside down (blocks fall upwards), swift (18% faster), marathon (a quarter longer),
fog, sharp. A simple bot in the tests wins every one of the levels.

**Variety:** neighbouring levels never share a style (`LevelConfig.vary`): the junk comes in seven
piles (`JunkPile`: scattered, well, stairs, hill, valley, slope, towers). Dig missions have no
stairs.
