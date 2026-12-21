# Sand Garden (Calm)

A small raked-sand garden. Each level shows a faint dotted pattern; drag to
rake grooves over it. Matching is forgiving: a pattern cell counts as covered
when any groove passes within 1 cell of it. Once coverage reaches the level's
threshold a chime plays and **DONE** appears. Finish whenever you like, or keep
raking and decorating first. Raking off the pattern is never penalised.
Switch to **STONE** to place up to 6 stones (tap a placed stone to remove it).

**Patterns** (5-level bands): straight lines → wavy lines → rings around 1-2
stones → lines + rings → spiral (2 → 3 turns) → waves + rings around 2
stones. Every pattern is an 8-connected cell path rasterised inside the grid
(3-cell margin), so it is always traceable.

**Difficulty curve:** pattern complexity per band; threshold 70% → 85%.

**Sandbox (endless):** no pattern, DONE always available, auto-ends after 5
minutes. Reports `raked`, `stones`.

**Stars:** always 3 for finishing (calm game). Score = coverage % + 5 per stone.
