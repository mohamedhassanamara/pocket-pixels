# Odd One Out (Focus)

A grid of the same small picture, except for one. Tap the odd one to go to the
next board. After 30 s on a board the odd picture is outlined, so a level can
never get stuck or run long.

**Four kinds of difference**, mixed within a level: missing or extra pixels, a
colour shade, a turn (90/180/270 degrees) and a mirror flip.

**Difficulty curve:** 4 to 6 boards per level; the grid grows 3x3, 4x4, 5x5,
6x6, 7x7, 8x8 at levels 1, 5, 11, 17, 22 and 27. Differences get subtler at
levels 9 and 19: pixel patches shrink 4, 2, 1 and shades go from a very
different main colour, to a neighbouring colour, to a neighbouring colour on a
small detail only.

**Shape mode:** colour boards are replaced by pixel boards with a patch of 3 to
5 missing pixels, so no board depends on colour.

**Stars:** star time = play time + 5 s per wrong tap. The par is the sum over
boards of 4.5 s + 0.15 s per cell. Within par: 3, within 2 x par: 2, otherwise 1.

**Difficulty mapping:** `tier` (difficulty × 29) stands for the level numbers above. Pictures come
mirrored half the time and from tier 6 in new colours. The par shrinks to 75% at the end.

**Valid by construction:** exactly one cell differs; turns and flips differ in at least 8 cells
of the outline.

**Modifiers:** swift (shorter par), marathon (two more boards), sway, fog, sharp.

**Variety:** neighbouring levels never share a style (`LevelConfig.vary`): all kinds of difference,
one kind or two (`OddTheme`), on boards of one size, growing or shrinking by one.
