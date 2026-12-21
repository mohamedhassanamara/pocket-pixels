# Grid Recall (Memory)

WATCH: a pattern of lit cells flashes on the grid. YOUR TURN: tap every cell
that was lit. A wrong tap is marked with a red cross. Three wrong taps in one
round reveal the answer and move on. Each level has 3 rounds and no fail state.

**Difficulty curve:** grid 3x3 (levels 1–5) → 4x4 (6–12) → 5x5 (13–21) → 6x6
(22–30). Lit cells 3 → 10 (never more than half the grid). Flash time is
`lerp(1.8, 1.2) + 0.08 × lit` seconds.

**Stars:** 0 errors → 3, at most 3 errors (one per round) → 2, otherwise 1.
