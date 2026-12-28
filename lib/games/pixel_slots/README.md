# Pixel Slots (Casino)

Three reels, one line. Pull the lever or tap SPIN; the reels stop left to right.

**Model:** each reel is a fixed strip of 20 symbols (`SlotModel.strips`): 6 cherries,
4 lemons, 4 plums, 3 bells, 2 stars, 1 seven. A spin draws one uniform, independent
stop per reel. The symbols above and below the line are simply the strip's neighbours,
and each reel rolls from its last stop to the drawn one. Nothing depends on chips,
missions or past spins.

| Line | Chance | Pays |
|---|---|---|
| 3 sevens | 1 / 8000 | x300 |
| 3 stars | 8 / 8000 | x75 |
| 3 bells | 27 / 8000 | x30 |
| 3 plums | 64 / 8000 | x15 |
| 3 lemons | 64 / 8000 | x10 |
| 3 cherries | 216 / 8000 | x5 |
| exactly 2 cherries, any place | 1512 / 8000 | x2 |

**RTP:** 92.675%, exact over all 8,000 results. Pays are whole bets, so it is the same
for 10, 25 and 50 chips. 23.65% of spins win.

**Tables:** 10 to 40 spins of about 2 seconds. Tags: `triple`, `cherries` (2 or 3).
