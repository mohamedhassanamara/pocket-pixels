# N-Back Blocks (Memory)

A block appears in one cell of a 3x3 grid each step (visible for 70 % of the
step). Tap MATCH when its cell is the same as the one N steps back. The first
N steps are WATCH only. Each scored step is a hit, miss, false alarm or
correct rejection. A pre-level note explains the current N.

**Generator:** exactly `round(30 % of scored steps)` targets (at least 3)
are placed at random steps. Non-target steps are forced to differ from the
cell N back, and from the previous cell so every step visibly moves.

**Difficulty curve:** 1-back (levels 1–10), 2-back (11–20), 3-back (21–30).
Within each band, scored steps rise (14→18, 16→20, 18→24) and the step time
drops by 0.4 s (1-back 2.2→1.8 s, 3-back 2.6→2.2 s).

**Stars:** accuracy = (hits + correct rejections) / scored steps.
≥ 90 % → 3, ≥ 75 % → 2, ≥ 60 % → 1, below that the level isn't cleared.
Stats: `accuracy` (0–100), `nbackPerfect3: 1` for a perfect 3-back level.

**Difficulty mapping:** `tier` (difficulty × 29) picks N and the place within its band. From tier
13 (World 5) *lures* appear: blocks that repeat a cell from one step too early or too late, up to
45% of the other steps.

**Valid by construction:** the number of matches is placed first and every other step is forced to
differ.

**Modifiers:** swift (faster steps), marathon (eight more blocks), decoys (a hollow block lights up
as well), sharp, negative.

**Variety:** neighbouring levels never share a style (`LevelConfig.vary`): five fields
(`NBackField`: all cells, ring, cross, corners, or one step at a time).
