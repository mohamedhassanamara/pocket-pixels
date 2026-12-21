# Pixel Paint (Calm)

Paint-by-number. Each level is one of 30 hand-made original pictures
(`pixel_paint_pictures_small.dart` / `_large.dart`), shown as a grid of numbered
cells. Pick a number in the palette at the bottom, then tap or drag across the
grid: only cells with the selected number get painted, so you can sweep
freely. Wrong cells are simply ignored (no penalty). When a number is finished
it gets a check mark and a chime, and the next open number is selected. A tiny
live preview at the bottom shows the picture as it appears. The picture's name
is revealed at the end.

**Difficulty curve:** grid size grows 12×12 (levels 1-6) → 14×14 (7-12) →
16×16 (13-18) → 18×18 (19-22) → 20×20 (23-26) → 24×24 (27-30). Pictures use
at most 8 colours; `.` cells are background and need no paint.

**Stars:** always 3 for finishing (calm game). Score = 2 per cell.
