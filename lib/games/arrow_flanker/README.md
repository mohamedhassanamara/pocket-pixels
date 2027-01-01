# Arrow Flanker (Focus)

A flanker task: five arrows appear in a row and you tap the direction of the
**middle** one (marked by an orange underline) while the outer four try to
mislead you.

- **Round:** 14 trials (level 1) up to 22 (level 30).
- **Directions:** left/right buttons for levels 1–15, a four-way d-pad
  (adds up/down) from level 16.
- **Trial mix:** incongruent share 30% → 75%; neutral bars (no direction)
  appear only in early levels; congruent trials fill the rest. With four
  directions some incongruent flankers point perpendicular.
- **Window:** 2.5 s down to 1.1 s; running out counts as a miss.
- **Jitter:** from level 11 the row shifts sideways a little each trial.
- **Stars:** 3★ accuracy ≥ 90% and average reaction ≤ 1000 ms (early) down
  to 750 ms (level 30); 2★ ≥ 75%; 1★ ≥ 50%; below that not cleared.
- **Stats:** `reactionMs`, `accuracy` (0–100), `flankerCostMs`
  (incongruent minus congruent average reaction).

**Difficulty mapping:** `tier` (difficulty × 29) stands for the level numbers above. From tier 17
(World 6) the row also jumps up and down. The window stops at 0.95 s, conflict at 85%.

**Valid by construction:** the middle arrow always points in a direction that has a button.

**Modifiers:** swift (shorter window), decoys (90% conflict), marathon (eight more rows), reverse
(tap the opposite; the marker turns red), sharp, negative.

**Variety:** neighbouring levels never share a style (`LevelConfig.vary`): four rhythms, four ways
for the row to move (`FlankerDrift`), and in every other level one direction comes more often.
