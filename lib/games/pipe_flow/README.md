# Pipe Flow (Play)

Tap a pipe to turn it a quarter clockwise. Lead water from the tap to every
flower. Loose ends do not matter, only that every flower gets water.

**Generation:** the network is grown first, from the tap outwards until the
board is full, so a solution always exists; dead ends become flowers. Then the
free tiles are turned at random until at most a third of the flowers are wet.
`PipeWater.flow` is the only flow check: the game, the generator and the tests
all use it. Any arrangement that waters every flower wins.

**Bridges** carry two separate pipes across each other and never need turning.
**Two waters:** each flower wants its own colour. Mixed water turns brown and
suits no flower.

**Difficulty curve:** 4x4, 5x5, 6x6, 7x7 and 8x8 from levels 1, 6, 12, 19 and
26. Bridges from level 13 (1 up to 4), the second water from level 19. On big
boards some pipes are bolted the right way round (15%, 30%, 45%), which keeps
them to a few minutes.

**Hint:** turns one wrong pipe the right way and bolts it, for 5 turns. Enough
hints always solve a level, so nobody gets stuck.

**Shape mode:** flower beds and taps show a drop or a diamond, and the water has
dots or a line.

**Stars:** par is the number of turns to the generated solution. Up to
1.5 x par + 3: 3 stars, up to 2.5 x par + 6: 2, otherwise 1.

**Difficulty mapping:** `tier` (difficulty × 29) stands for the level numbers above; there are at
most four bridges. The turn limits shrink to 75% at the end, never below the par.

**Modifiers:** reverse (a tap turns against the clock; par and hints count that way), fog, sharp,
time bonus, negative.

**Variety:** neighbouring levels never share a style (`LevelConfig.vary`): five ways to grow
(`PipeStyle`: mixed, river, grid, bush, comb) on six grounds (`PipeGround`), where up to four stones
stand in the way from 5x5 on. Stones lower the share of bolted pipes, so the number of turns stays
the same.
