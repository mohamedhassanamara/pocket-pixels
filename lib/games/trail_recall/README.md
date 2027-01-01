# Trail Recall (Memory)

A hiker walks a trail tile by tile; then the trail disappears and the player traces the same
steps with a finger (or taps them). Three trails per level, each a step longer.

A wrong tile counts as a mistake and the whole trail is shown again; tiles already found stay
found. The start is always marked. While dragging, only the middle of a tile counts.

**Difficulty curve:** 4 to 14 steps or a little more, grids of 4x4, 5x5 (level 7) and 6x6 (level 19), and
from level 13 trails that cross their own path once, from level 24 twice. A crossing always
goes straight over a straight piece.

**Stars:** 3 without a mistake, 2 with up to two, otherwise 1.

**Difficulty mapping:** `tier` (difficulty × 29) picks grid and crossings (a third one past the
last World), difficulty the length and the hiker's pace.

**Valid by construction:** a trail is a connected walk, crossings go straight over a straight
piece.

**Modifiers:** swift (faster hiker), marathon (five trails), reverse (walk from the flag back to
the start), sharp, negative.

**Variety:** neighbouring levels never share a style (`LevelConfig.vary`): four ways to run
(`TrailStyle`: wander, sweep, twist, edge).
