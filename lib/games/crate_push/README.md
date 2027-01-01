# Crate Push (Play)

Warehouse puzzle: walk with swipes (one step per ~¾ tile of drag) or the
on-screen pad, push crates (never pull) until every crate sits on a pink
target. Undo (unlimited, also reverts the counters) and restart are free.
There is no fail state; a stuck position is fixed with undo.

**Levels:** every level is made backwards by `CratePushGenerator`. It draws a random room with the
crates already on their goals and searches breadth first through everything that can come before:
walking back and *pulling* crates away. A step back is one step forward later, so the depth of a
position in that search is exactly the fewest moves that solve it: generator and solver are the
same search. It then picks a position as deep as the level wants, with as many crates as possible
away from the goals. The search looks at no more than 26,000 positions per room and 6 rooms per
level, which takes a few milliseconds.

**Classic World:** the 30 original hand-made maps (`crate_push_levels.dart`), open from the start.
1 crate (1-6), 2 (7-16), 3 (17-24), 4 (25-30); best solutions 3 to 60 moves.

**Difficulty mapping** (`tier` = difficulty × 29): rooms 4x4 to 7x6, 1 to 4 crates (more at tiers 4,
14 and 27), best solutions of 6 to 58 moves, up to 70 past the last World.

**Modifiers:** upside down, fog, sharp, time bonus, negative.

**Solver:** `CrateSolver.minPushes` is a push-level BFS (state = crate set +
player position normalised to the smallest reachable cell, with dead-square
pruning from reverse "pull" reachability). `CrateSolver.minMoves` is a
step-level BFS that yields the optimal move count. Tests use
both on the Classic maps and `minMoves` to confirm the generator's own counts.

**Stars:** moves ≤ optimal + max(4, optimal / 5) → 3 ("GOAL"; that margin halves by World 10),
≤ 2 × optimal + 10 → 2, otherwise 1.

**Variety:** neighbouring levels never share a style (`LevelConfig.vary`): six floor plans
(`CratePlan`: rubble, hall, pillars, doorway, round, island), four ways to place the targets
(`CrateGoals`), and rooms lie or stand in turns. If a plan turns out too easy, loose blocks and up
to 40 rooms are tried.
