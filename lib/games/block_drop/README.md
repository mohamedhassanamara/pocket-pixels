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
- Missions: every third level is "survive N seconds" (40 -> 120 s), the
  others are "clear N lines" (4 -> 20). Gravity goes from 0.75 to 0.18 s per
  row and up to 6 junk rows (one gap each) start on the board. Line missions
  fail after 4:30, so a level is always under 5 minutes.
- Stars: line missions by time (<= 7 s per line = 3, <= 12 s = 2); survive
  missions by lines cleared (target/10 = 3, target/20 = 2).
- Endless: gravity speeds up 15% every 10 lines (min 0.1 s/row); score is
  100/300/500/800 per 1-4 lines plus drop points. Stars at 20 / 40 lines.
