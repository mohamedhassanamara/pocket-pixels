import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/pixel_paint/pixel_paint_generator.dart';
import 'package:pocket_pixels/games/pixel_paint/pixel_paint_pictures.dart';

class PaintLevel {
  PaintLevel(this.picture) : size = picture.grid.length {
    for (final row in picture.grid) {
      for (final ch in row.split('')) {
        if (ch == '.') {
          target.add(-1);
          continue;
        }
        final c = int.parse(ch, radix: 16);
        var n = colors.indexOf(c);
        if (n < 0) {
          colors.add(c);
          n = colors.length - 1;
        }
        target.add(n);
      }
    }
  }

  final PaintPicture picture;
  final int size;

  /// Palette index per number; number `i` is shown to the player as `i + 1`.
  final List<int> colors = [];

  /// Number per cell (row-major), -1 = background.
  final List<int> target = [];

  int get paintable => target.where((t) => t >= 0).length;
}

abstract final class PixelPaintGenerator {
  static PaintLevel generate(LevelConfig config) {
    if (config.mode != LevelMode.classic) return PaintLevel(PaintPictureGenerator.generate(config));
    return PaintLevel(kPaintPictures[config.levelIndex.clamp(0, kPaintPictures.length - 1)]);
  }

  /// Calm game: finishing is always 3 stars.
  static int stars() => 3;

  static int score(int cells) => cells * 2;
}

/// Pure paint-by-number rules. Only cells whose number is selected get painted;
/// other taps are ignored (no penalty).
class PaintLogic {
  PaintLogic(this.level)
    : painted = List.filled(level.target.length, false),
      _left = List.filled(level.colors.length, 0) {
    for (final t in level.target) {
      if (t >= 0) _left[t]++;
    }
    _remaining = level.paintable;
  }

  final PaintLevel level;
  final List<bool> painted;
  final List<int> _left;
  late int _remaining;
  int selected = 0;

  bool get done => _remaining == 0;
  double get progress => level.paintable == 0 ? 1 : 1 - _remaining / level.paintable;
  int leftOf(int number) => _left[number];
  bool numberDone(int number) => _left[number] == 0;

  void select(int number) {
    if (number >= 0 && number < level.colors.length) selected = number;
  }

  /// Paints cell [i] if it carries the selected number. Returns true if painted.
  bool paint(int i) {
    if (i < 0 || i >= painted.length || painted[i] || level.target[i] != selected) return false;
    painted[i] = true;
    _left[selected]--;
    _remaining--;
    return true;
  }

  /// After a number is finished, the next unfinished number (or -1).
  int nextOpen() {
    for (var k = 1; k <= level.colors.length; k++) {
      final n = (selected + k) % level.colors.length;
      if (!numberDone(n)) return n;
    }
    return -1;
  }
}
