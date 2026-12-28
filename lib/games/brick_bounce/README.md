# Brick Bounce (Play)

Drag anywhere to move the paddle; lift your finger to launch the ball (it
also launches by itself after 1.6 s). Break every breakable brick to clear the
level. Missing the ball with no other balls in play costs one of 3 lives.

- Bricks: colour letters = 1 hit, steel = 2 hits (shows a crack), gold = 3
  hits, riveted slate = unbreakable (doesn't count towards clearing).
- Capsules (14% drop chance): arrows = wide paddle (12 s), dots = multi-ball
  (+2 balls), hourglass = slow ball (10 s).
- Every layout is generated (`BrickLevels.generate`): one of ten patterns (wall, checker, arrow,
  diamond, arches, rings...) mirrored left to right, or one time in four a hand-made template. Then
  unbreakable walls go in, tested so that nothing is ever sealed off, and random mirrored pairs of
  bricks turn to steel or gold until the wall takes exactly as many hits as the level asks for.
- When no brick is hit for 6 seconds, two more balls come to help, so the last brick never drags on.
- The ball gains up to 30% speed during a level. A level fails after 4:30, so runs stay under 5
  minutes.
- Stars: 3/2/1 by lives left, minus one (never below 1) when slower than par
  (30 s + 1.3 s per brick hit point, 25% less by World 10).
- Endless: cleared layouts are replaced by new seeded ones (+1 life, max 5);
  stars by score (2000 / 4000).

Physics (`brick_bounce_logic.dart`) is pure Dart: sub-stepped ball movement,
AABB push-out reflection, paddle-angle bounce with small seeded jitter.

**Difficulty mapping:** hits to clear the wall 36 to 88 (at most 115), ball speed 125 to 185 px/s
(at most 205), steel from tier 3 (difficulty × 29), walls from 5, gold from 10, 5 to 11 rows.

**Modifiers:** upside down (the wall stands at the bottom), swift (ball 12% faster), marathon (20%
more hits), fog, sharp.

**Variety:** neighbouring levels never share a style (`LevelConfig.vary`): eighteen patterns, five
ways to colour them (`BrickPaint`) and five places where steel begins (`BrickArmour`) take turns;
every fifth wall is hand-made. Thin shapes get a plain background, walls never stand in the middle,
and the cell above a wall stays clear so no brick is out of reach.
