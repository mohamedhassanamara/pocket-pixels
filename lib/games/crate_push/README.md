# Crate Push (Play)

Warehouse puzzle: walk with swipes (one step per ~¾ tile of drag) or the
on-screen pad, push crates (never pull) until every crate sits on a pink
target. Undo (unlimited, also reverts the counters) and restart are free.
There is no fail state; a stuck position is fixed with undo.

**Levels:** 30 original hand-made maps (max 10x10) in `crate_push_levels.dart`.
Difficulty: 1 crate (levels 1–6) → 2 crates (7–16) → 3 crates (17–24) →
4 crates (25–30); optimal pushes rise 2 → 14 and optimal moves 3 → 60.

**Solver:** `CrateSolver.minPushes` is a push-level BFS (state = crate set +
player position normalised to the smallest reachable cell, with dead-square
pruning from reverse "pull" reachability). `CrateSolver.minMoves` is a
step-level BFS that yields the optimal move count. The unit test checks that
every level is enclosed, solvable, and matches the recorded optimal counts.

**Stars:** moves ≤ optimal + max(4, optimal / 5) → 3 ("GOAL"),
≤ 2 × optimal + 10 → 2, otherwise 1.
