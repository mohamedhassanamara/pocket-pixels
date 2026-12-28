# Laser Mirrors (Play)

A beam enters from the left. Tap mirrors to turn them until the beam passes through every
crystal. Splitters (yellow, dashed) turn half of the light and let the rest through; frames
take a loose mirror from the tray; bricks stop the beam.

**Generator:** draws a finished beam first by putting mirrors and splitters in its way, sets
crystals on the lit path, adds frames, spare mirrors and bricks where no light falls, then
turns the pieces. An exhaustive search finds the fewest taps to a solution and throws out
boards that need too few, so every level can be solved and none starts solved.

**Difficulty curve:** 5x6 to 7x8 cells, 2 to 6 mirrors, splitters from level 9 (two from
level 21), loose mirrors from level 13 (two from level 23), 1 to 5 crystals.

**Stars:** 3 up to 1.6x the fewest taps + 2 (shown on screen), 2 up to 3x + 4, otherwise 1.
There is no way to fail.

**Difficulty mapping:** `tier` (difficulty × 29) stands for the level numbers above, up to 7
mirrors past the last World. The tap limits shrink to 65% at the end, but never below one tap more
than the best solution.

**Modifiers:** upside down, fog, sharp, time bonus, negative.

**Variety:** neighbouring levels never share a style (`LevelConfig.vary`): fields are square, tall
or taller (one or two rows more than columns), bricks stand in five ways (`LaserWalls`), and each
level has a little more of one thing (`LaserMix`).
