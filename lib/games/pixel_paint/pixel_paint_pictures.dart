import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/pixel_paint/pixel_paint_pictures_large.dart';
import 'package:pocket_pixels/games/pixel_paint/pixel_paint_pictures_small.dart';

class PaintPicture {
  const PaintPicture(this.name, this.grid);

  final String name;

  /// Square grid; hex digit = palette index, `.` = background (not painted).
  final Sprite grid;
}

/// All 30 pictures in level order, 12x12 growing to 24x24.
/// Drawn with a tiny shape script, then hand-touched; edit the grids freely.
const List<PaintPicture> kPaintPictures = [...kPaintPicturesSmall, ...kPaintPicturesLarge];
