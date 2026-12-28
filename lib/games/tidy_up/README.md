# Tidy Up (Calm)

A messy pile of pixel items sits on a rug; a shelf above has a dotted
outline for each one. Drag an item onto the outline with the same **shape and
symbol** (colour matches too, but the symbol alone is enough). Within 14 px of a
free outline, it snaps in with a chime. Dropping it on the wrong outline, or
anywhere on the shelf that isn't a match, slides it gently back to the pile
and counts one misdrop. Items dropped in the pile area just stay where you
put them. No timer, no fail state.

**Generator:** every item is created together with its own slot. Both are
packed without overlap (shelf 7×4/5, pile 8×7 cells), so every item always
has a fitting slot. Identical items can use either matching slot.

**Difficulty mapping** (`tier` = difficulty × 29): items 3 to 10 (at most 11); a new shape every 2.5
tiers (dot, wide, tall, square, L, bar, J, T, pole, zigzag, cup, plus); kinds 2 to 6; the shelf
grows to 5 rows at tier 10.

**Modifiers:** only gentle ones: dawn, dusk or moonlight over the scene, rain, snow, or quieter music.

**Stars (gentle):** misdrops ≤ max(2, items/2) → 3, ≤ 2 × items → 2, otherwise 1.

**Variety:** neighbouring levels never share a style (`LevelConfig.vary`): five themes (`TidyTheme`:
mixed, flat, upright, chunky, twins).
