# Steady Path (Focus)

Trace a pixel corridor with one finger from the green START pad to the
yellow/orange flag without touching the walls.

- **Generation:** a waypoint walk on a coarse grid that always moves down
  (vertical steps of at least 2 rows, then a horizontal run), so the corridor
  is connected by construction and never touches itself. Tests BFS every
  level from START to END.
- **Difficulty:** corridor width 20 px (level 1) down to 13 px (level 30);
  vertical steps shrink and horizontal runs lengthen, so later corridors are
  longer and twistier.
- **Walls:** touching one shakes the screen and sends you back to START
  (unlimited tries, so it stays fair). Fast swipes are checked along the whole
  segment, so you cannot jump across a wall.
- **Lifting your finger** pauses the trace; put it back near the white marker
  to continue.
- **Stars:** 3★ no wall touches and time ≤ 3 s + 0.45 s per corridor cell;
  2★ at most 2 touches; otherwise 1★.
- **Stats:** `touches`, `timeMs`.

**Difficulty mapping:** the numbers above follow the difficulty; the corridor never gets narrower
than 12 px. The par for three stars shrinks to 70% at the end.

**Modifiers:** upside down (the way leads up), swift (shorter par), fog, sharp, negative.

**Variety:** neighbouring levels never share a style (`LevelConfig.vary`): five corridors
(`SteadyStyle`: wander, sweep, stairs, zigzag, funnel).
