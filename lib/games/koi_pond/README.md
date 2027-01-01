# Koi Pond (Calm)

Tap the water: a ripple spreads and a pellet of food drops. The closest koi
that notices it swims over to eat. Use the food to lead each koi to the lily of
its own colour. A koi that gets close to its lily swims the last bit by itself,
settles there and the flower opens fully; each snack on the way opens it a
little. No timer and no way to fail. Wrong koi eating the food does no harm.

**Difficulty mapping** (`tier` = difficulty × 29): 2 koi at the start, then 3, 4, 5 and 6 from tiers
5, 12, 19 and 25. Rocks to swim around appear at tier 7 (up to 4). Koi notice food from 80 px at
first but only from 52 px at the end (at least 46), and start further from home.

**Modifiers:** only gentle ones: dawn, dusk or moonlight over the scene, rain, snow, or quieter music.

**Shape mode:** each koi and its lily carry the same symbol.

**Zen (endless):** a free pond. Every snack opens the nearest lily one step, and
open lilies slowly close again. Ends with DONE or after 5 minutes.

**Stars:** always 3 for finishing (calm game). Score = 50 per koi home + 5 per
snack.

**Variety:** neighbouring levels never share a style (`LevelConfig.vary`): lilies grow anywhere, in
a ring, on the banks, the shores or along a stream (`PondShape`).
