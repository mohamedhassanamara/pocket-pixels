# Market List (Memory)

REMEMBER: a shopping list of pixel foods is shown. Tap GOT IT when ready, or
wait for the timer. PICK: tap every listed food on the shelf; the other items
are decoys. From level 16 on, the list must be picked in the listed order
(the next number is shown, never the item). 3 mistakes fail the level.

**Generator:** picks distinct foods for the whole shelf, takes the first
`n` as the list, then shuffles the shelf. So every list item is on the shelf
and no decoy repeats.

**Difficulty curve:** list length 3 → 8; shelf 3x3 (levels 1–8) → 4x3 (9–18)
→ 4x4 (19–30); memorise time `1.5 + n × lerp(1.6, 1.1)` seconds; ordered
recall from level 16.

**Stars:** 0 mistakes → 3, 1 → 2, 2 → 1.

All 18 food sprites are original 10x10 grids in `market_list_sprites.dart`.

**Difficulty mapping:** `tier` (difficulty × 29) picks shelf and ordered recall, difficulty the
list length (at most 8) and the seconds per food, which keep falling past the last World.

**Modifiers:** swift (less time with the list), reverse (pick the list from bottom to top), sharp,
time bonus, fog.

**Variety:** neighbouring levels never share a style (`LevelConfig.vary`): shelves of 8 or 9, then
12, then 15 or 16 places in different grids. The order counts in one of three levels from tier 2 and
in two of three from tier 15 (this replaces "from level 16" above); early ordered lists get 15% more
time, late free ones 15% less.
