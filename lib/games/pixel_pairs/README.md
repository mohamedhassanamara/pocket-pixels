# Pixel Pairs (Memory)

Flip two cards per turn; matching symbols stay face up. Mismatches flip back
after 0.75 s. The level ends when every pair is found (no fail state).

**Difficulty mapping** (`tier` = difficulty × 29): the grid grows 2x3 → 2x4 → 3x4 →
4x4 → 4x5 → 4x6 → 5x6 → 6x6 (`PixelPairsGenerator.sizeFor`). From World 6 cards
are restless: after every 8th mismatch, later every 3rd, two closed cards trade
places in plain sight. Symbols are sampled from 18 shapes, each in its own colour.

**Valid by construction:** every symbol is dealt exactly twice.

**Modifiers:** swift (cards turn back sooner), sway, sharp, time bonus, negative.

**Stars:** mismatches ≤ pairs → 3, ≤ 2 × pairs → 2, otherwise 1. From World 4 both
limits shrink, to 70% at the end.

**Variety:** neighbouring levels never share a style (`LevelConfig.vary`): the table is a block, a
block on its side, or has its corners, its middle or both cut out (`PairsTable`). The number of
cards never changes with the shape.
