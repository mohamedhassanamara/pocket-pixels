# Pixel Paint (Calm)

Paint-by-number. Each level is a picture of its own, shown as a grid of numbered
cells. Pick a number in the palette at the bottom, then tap or drag across the
grid: only cells with the selected number get painted, so you can sweep
freely. Wrong cells are simply ignored (no penalty). When a number is finished
it gets a check mark and a chime, and the next open number is selected. A tiny
live preview at the bottom shows the picture as it appears. The picture's name
is revealed at the end.

**Generator** (`PaintPictureGenerator`): levels take turns between three motifs. *Creatures* are
mirrored: a head with ears, horns or a crest, from 16 cells on a body with arms and feet, then
markings, a face and an outline. *Landscapes* stack a sky with sun or moon and clouds, a ridge and a
foreground with trees, a boat, a cottage or snowy peaks. *Mandalas* repeat one eighth of a circle or
square with rings and a woven accent. A picture needs three to eight colours without stray cells;
otherwise the next one is drawn.

**Gallery World:** the 30 original hand-made pictures (`pixel_paint_pictures_small.dart` /
`_large.dart`), open from the start.

**Difficulty mapping** (`tier` = difficulty × 29): 12x12 cells, then 14 from tier 6, 16 from 12, 18
from 18, 20 from 22 and 24 from 26. Creatures may get a painted background from tier 14.

**Modifiers:** only gentle ones: dawn, dusk or moonlight over the scene, rain, snow, or quieter music.

**Stars:** always 3 for finishing (calm game). Score = 2 per cell.
