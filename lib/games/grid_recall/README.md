# Grid Recall (Memory)

WATCH: a pattern of lit cells flashes on the grid. YOUR TURN: tap every cell
that was lit. A wrong tap is marked with a red cross. Three wrong taps in one
round reveal the answer and move on. Each level has 3 rounds and no fail state.

**Difficulty curve:** grid 3x3 (levels 1–5) → 4x4 (6–12) → 5x5 (13–21) → 6x6
(22–30). Lit cells 3 → 10 (never more than half the grid). Flash time is
`lerp(1.8, 1.2) + 0.08 × lit` seconds.

**Stars:** 0 errors → 3, at most 3 errors (one per round) → 2, otherwise 1.

**Difficulty mapping:** `tier` (difficulty × 29) picks the grid, difficulty the lit cells (3 → 12)
and the flash time. From tier 17 (World 6) one to four *hollow* cells flash along; tapping one is
a mistake.

**Valid by construction:** a round lights distinct cells, never more than half the grid, and
hollow cells are never lit ones.

**Modifiers:** swift (shorter flash), decoys (two more hollow cells), marathon (five rounds),
reverse (the pattern has to be tapped as if the board was turned upside down), sharp, negative.

**Variety:** neighbouring levels never share a style (`LevelConfig.vary`): six shapes of the lit
cells (`RecallShape`: loose, mirrored, spun, patch, lines, frame).
