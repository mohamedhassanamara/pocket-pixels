# Color Clash (Focus)

A Stroop task. A colour word (RED, BLUE, ...) is drawn in an ink colour that
often does not match. Tap the answer button with the **ink** colour.

- **Round:** 12 trials (level 1) up to 20 (level 30); always under ~1 minute.
- **Colours:** 3 (levels 1–6), 4 (7–18), 5 (19–26), 6 (27–30).
- **Answer window:** 3.0 s down to 1.3 s; running out counts as a miss.
- **Incongruent share:** 30% rising to 80% of trials.
- **Shape mode** (colourblind setting): every ink has a unique shape
  (red heart, blue drop, green leaf, yellow star, orange sun, pink flower)
  drawn under the word and on the buttons, so you can match shapes.
- **Stars:** 3★ accuracy ≥ 90% and average reaction ≤ 1300 ms (early) down to
  950 ms (level 30); 2★ ≥ 75%; 1★ ≥ 50%; below that the level is not cleared.
- **Stats:** `reactionMs` (avg of correct answers), `accuracy` (0–100), `mistakes`.

**Difficulty mapping:** `tier` (difficulty × 29) stands for the level numbers above. From tier 17
(World 6) the rule switches within a level: 15% to 45% of the trials come on a bright strip and ask
for the *word* instead of the ink. The window never falls below 1.1 s.

**Valid by construction:** word and ink are always among the buttons, so every trial has one
right answer.

**Modifiers:** swift (shorter window), marathon (eight more words), reverse (always the word),
sharp, sway.

**Variety:** neighbouring levels never share a style (`LevelConfig.vary`): four rhythms
(`games/depth/rhythm.dart`) for the clashing words, and the rule changes every card or holds for
three or five.
