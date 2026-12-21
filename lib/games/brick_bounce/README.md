# Brick Bounce (Play)

Drag anywhere to move the paddle; lift your finger to launch the ball (it
also launches by itself after 1.6 s). Break every breakable brick to clear the
level. Missing the ball with no other balls in play costs one of 3 lives.

- Bricks: colour letters = 1 hit, steel = 2 hits (shows a crack), gold = 3
  hits, riveted slate = unbreakable (doesn't count towards clearing).
- Capsules (14% drop chance): arrows = wide paddle (12 s), dots = multi-ball
  (+2 balls), hourglass = slow ball (10 s).
- Layouts are 10 string-grid templates (`brick_bounce_levels.dart`) with
  seeded variation: mirroring, colour shift, 1-hit bricks upgraded to steel
  (chance rises with difficulty), steel upgraded to gold past the midpoint, and
  an extra filler row on the 2nd and 3rd pass through the templates.
- Ball speed rises from 125 to 185 px/s across the 30 levels and up to +30%
  during a level. A level fails after 4:30 so runs stay under 5 minutes.
- Stars: 3/2/1 by lives left, minus one (never below 1) when slower than par
  (30 s + 1.3 s per brick hit point).
- Endless: cleared layouts are replaced by new seeded ones (+1 life, max 5);
  stars by score (2000 / 4000).

Physics (`brick_bounce_logic.dart`) is pure Dart: sub-stepped ball movement,
AABB push-out reflection, paddle-angle bounce with small seeded jitter.
