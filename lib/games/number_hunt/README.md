# Number Hunt (Focus)

A Schulte-grid search: tap the numbers 1 → N in order as fast as you can.

- **Grid size:** 3×3 (levels 1–5), 4×4 (6–12), 5×5 (13–20), 6×6 (21–30).
- **Distractors:** from level 9 some tiles get saturated colours (more each
  level); from level 17 digits are tinted too, so colour never hints at order.
- **Penalty:** each wrong tap adds 2 s to the scored time and shakes the screen.
- **Stars** (scored time = play time + penalties, N = cells):
  3★ ≤ 3 + 1.2·N s, 2★ ≤ 6 + 2·N s, otherwise 1★.
- **Stats:** `mistakes`, `timeMs`.
