# Pixel Pairs (Memory)

Flip two cards per turn; matching symbols stay face up. Mismatches flip back
after 0.75 s. The level ends when every pair is found (no fail state).

**Difficulty curve:** grid grows 2x3 → 3x4 → 4x4 → 4x5 → 5x6 → 6x6 over the 30
levels (see `PixelPairsGenerator.sizeFor`). Symbols are sampled per level from
18 distinct shapes, each in its own colour.

**Stars:** mismatches ≤ pairs → 3, ≤ 2 × pairs → 2, otherwise 1.
