# Go / No-Go (Focus)

Critters pop up one at a time on a 3×4 grid. Tap the round yellow smiley
(go); ignore everything else (no-go). A legend at the top shows which is which.

- **Round:** 16 stimuli (level 1) up to 26 (level 30), first one always a go.
- **Window:** each critter stays 1.4 s, shrinking to 0.55 s; gaps 0.55 → 0.3 s.
- **No-go share:** 25% → 40%.
- **Look-alikes:** from level 11 some no-go critters use the same yellow and
  orange as the smiley but have a square, horned body, so only shape tells
  them apart (30% of no-gos, rising to 75%).
- **Stars:** accuracy = (hits + correct rejections) / total.
  3★ ≥ 95%, 2★ ≥ 85%, 1★ ≥ 60%, below that the level is not cleared.
- **Stats:** `reactionMs` (avg hit), `accuracy` (0–100), `falseAlarms`, `misses`.

**Difficulty mapping:** `tier` (difficulty × 29) stands for the level numbers above; the window
stops at 0.5 s.

**Valid by construction:** one critter at a time, the first one always to be tapped.

**Modifiers:** swift (12% less time), decoys (every wrong critter is a look-alike), marathon (ten
more), reverse (tap all but the smiley), sharp.

**Variety:** neighbouring levels never share a style (`LevelConfig.vary`): four rhythms and five
paths of the critters (`CritterPath`: anywhere, sides, parade, rim, near).
