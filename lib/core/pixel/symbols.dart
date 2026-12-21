import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/palette.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';

/// 18 distinct 8x8 white masks, meant to be drawn tinted (see [drawSymbol]).
/// Shapes are distinct on their own so they work without colour.
abstract final class Symbols {
  static const List<Sprite> masks = [
    ['.44..44.', '44444444', '44444444', '44444444', '.444444.', '..4444..', '...44...', '........'], // heart
    ['...44...', '...44...', '44444444', '.444444.', '..4444..', '.44..44.', '44....44', '........'], // star
    ['..4444..', '.44..4..', '44......', '44......', '44......', '.44..4..', '..4444..', '........'], // moon
    ['4..44..4', '.444444.', '.444444.', '44444444', '44444444', '.444444.', '.444444.', '4..44..4'], // sun
    ['...4....', '...44...', '..444...', '.44444..', '4444444.', '4444444.', '.44444..', '..444...'], // drop
    ['.....444', '...44444', '..444444', '.4444.44', '.444.444', '.44.444.', '.4.444..', '4.......'], // leaf
    ['....444.', '...444..', '..444...', '.444444.', '...444..', '..444...', '.444....', '.44.....'], // bolt
    ['...44444', '...4...4', '...4...4', '...4...4', '.444..44', '4444.444', '444..44.', '........'], // note
    ['........', '.444....', '4...4...', '4...4444', '4...4.4.', '.444..4.', '........', '........'], // key
    ['...44...', '..4444..', '.444444.', '.444444.', '.444444.', '44444444', '...44...', '........'], // bell
    ['........', '.4444..4', '444444.4', '4.444444', '444444.4', '.4444..4', '........', '........'], // fish
    ['..4444..', '.444444.', '44.44.44', '44444444', '...44...', '...44...', '..4444..', '........'], // mushroom
    ['.44444..', '4444444.', '44.4.44.', '4444444.', '4444444.', '4444444.', '4.4.4.4.', '........'], // ghost
    ['.....44.', '....4...', '...4.4..', '..4...4.', '.444.444', '4444444.', '.44..44.', '........'], // cherry
    ['...44...', '..4444..', '.444444.', '44444444', '.444444.', '..4444..', '...44...', '........'], // diamond
    ['...44...', '..4444..', '.444444.', '44444444', '.44..44.', '.44..44.', '.44..44.', '........'], // house
    ['........', '444444..', '4444444.', '444444.4', '444444.4', '4444444.', '.4444...', '444444..'], // cup
    ['..4..4..', '.444444.', '..4444..', '.444444.', '..4..4..', '...44...', '..4444..', '...44...'], // flower
  ];

  /// A distinct colour per symbol.
  static const List<int> colors = [
    P.red, P.yellow, P.lilac, P.orange, P.blue, P.green, P.yellow, P.pink, P.sand, //
    P.orange, P.teal, P.red, P.white, P.red, P.teal, P.brown, P.sand, P.pink,
  ];

  static int get count => masks.length;
}

final Paint _tint = Paint()
  ..isAntiAlias = false
  ..filterQuality = FilterQuality.none;

/// Draws symbol [i] tinted with its own colour (or [color]).
void drawSymbol(Canvas canvas, int i, double x, double y, {double scale = 1, Color? color}) {
  _tint.colorFilter = ColorFilter.mode(color ?? pc(Symbols.colors[i % Symbols.count]), BlendMode.srcIn);
  SpriteAtlas.instance.draw(canvas, Symbols.masks[i % Symbols.count], x, y, scale: scale, paint: _tint);
}

/// Draws any white-mask sprite tinted with [color].
void drawTinted(Canvas canvas, Sprite sprite, double x, double y, Color color, {double scale = 1}) {
  _tint.colorFilter = ColorFilter.mode(color, BlendMode.srcIn);
  SpriteAtlas.instance.draw(canvas, sprite, x, y, scale: scale, paint: _tint);
}
