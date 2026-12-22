# Sand Garden (Calm)

A small raked-sand garden. Each level shows a faint dotted pattern; drag to
rake grooves over it. Matching is forgiving: a pattern cell counts as covered
when any groove passes within 1 cell of it. Once coverage reaches the level's
threshold a chime plays and **DONE** appears. Finish whenever you like, or keep
raking and decorating first. Raking off the pattern is never penalised.
Switch to **STONE** to place up to 6 stones (tap a placed stone to remove it).

**Patterns:** eleven figures (lines, waves, rings around a stone, zigzag, spiral, diamonds, scallops,
flower, columns, long rings, star), each with random size, slant, petals and phase. Every pattern is
an 8-connected cell path rasterised inside the grid, so it is always traceable.

**Difficulty mapping** (`tier` = difficulty × 29): a new figure every 2 tiers; one figure at first,
two below each other from tier 8, three from tier 20; more lines, rings and turns; coverage needed
70% to 85% (at most 88%).

**Modifiers:** only gentle ones: dawn, dusk or moonlight over the scene, rain, snow, or quieter music.

**Sandbox (endless):** no pattern, DONE always available, auto-ends after 5
minutes. Reports `raked`, `stones`.

**Stars:** always 3 for finishing (calm game). Score = coverage % + 5 per stone.
