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

**Difficulty curve:** items 3 → 10; shapes unlock every 4 levels (dot, wide,
tall, square, L, bar, J, T); kinds 2 → 6; the shelf grows to 5 rows at
level 11.

**Stars (gentle):** misdrops ≤ max(2, items/2) → 3, ≤ 2 × items → 2, otherwise 1.
