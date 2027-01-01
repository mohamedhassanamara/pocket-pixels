# Number Hunt (Focus)

A Schulte-grid search: tap the numbers 1 → N in order as fast as you can.

- **Grid size:** 3×3 (levels 1–5), 4×4 (6–12), 5×5 (13–20), 6×6 (21–30).
- **Distractors:** from level 9 some tiles get saturated colours (more each
  level); from level 17 digits are tinted too, so colour never hints at order.
- **Penalty:** each wrong tap adds 2 s to the scored time and shakes the screen.
- **Stars** (scored time = play time + penalties, N = cells):
  3★ ≤ 3 + 1.2·N s, 2★ ≤ 6 + 2·N s, otherwise 1★.
- **Stats:** `mistakes`, `timeMs`.

**Difficulty mapping** (`tier` = difficulty × 29, the "level" of the lists above): grid and
colours follow the tier. From tier 13 (World 5) the numbers start anywhere up to 99 - N, so the
order can't be read off from habit. Star limits shrink to 78% at the end.

**Valid by construction:** the board is a shuffled run of N numbers.

**Modifiers:** reverse (count down), swift (shorter star limits), decoys (every tile coloured),
sway, negative.

**Variety:** neighbouring levels never share a style (`LevelConfig.vary`): numbers go up in steps of
1, 2, 3 or 5 (the next one is always shown on top), and coloured tiles lie in six patterns
(`HuntPaint`).
