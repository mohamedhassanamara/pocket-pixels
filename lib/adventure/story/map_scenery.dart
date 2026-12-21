import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/adventure/story/story_models.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';

/// Small map decorations. `x` and `y` are tinted per chapter.
abstract final class Scenery {
  static const Sprite tree = ['..xx..', '.xxxx.', 'xxyxxx', 'xxxxyx', '.xxxx.', '..ff..', '..ff..'];
  static const Sprite pillar = ['xxxxxx', '.yxxy.', '.yxxy.', '.yxxy.', '.yxxy.', '.yxxy.', 'xxxxxx'];
  static const Sprite volcano = ['..5665..', '..x56x..', '.xx6xxx.', '.xxxx5x.', 'xxyxxxxx', 'xxxxxyxx'];
  static const Sprite pine = ['...x...', '..xxx..', '.4xxx4.', '..xxx..', '.xxxxx.', '44xxx44', '...f...'];
  static const Sprite cloud = ['...xxx....', '.xxxxxxx..', 'xxxxxxxxxx', 'yxxxxxxxxy', '.yyyyyyyy.'];
  static const Sprite tower = ['x.xx.x', 'xxxxxx', '.xyyx.', '.xyyx.', '.xxxx.', '.xxxx.', 'xxxxxx'];

  static Sprite _tint(Sprite s, String x, String y) => [for (final r in s) r.replaceAll('x', x).replaceAll('y', y)];

  /// One decoration per chapter, in order.
  static final List<Sprite> byChapter = [
    _tint(tree, '8', '7'),
    _tint(pillar, '3', 'b'),
    _tint(volcano, '2', '1'),
    _tint(pine, '9', 'a'),
    _tint(cloud, '4', '3'),
    _tint(tower, '2', '7'),
  ];
}

/// Fills an area with a chapter's ground, speckles and decorations.
class SceneryPainter extends CustomPainter {
  const SceneryPainter(this.chapter, {this.cell = 4});

  final StoryChapter chapter;
  final double cell;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = pc(chapter.ground));
    final rng = SeededRng(chapter.number * 977);
    final speck = Paint()..color = pc(chapter.detail).withValues(alpha: 0.35);
    final cols = size.width ~/ cell;
    final rows = size.height ~/ cell;
    if (cols < 12 || rows < 12) return;
    for (var i = 0; i < cols * rows ~/ 40; i++) {
      final at = Offset(rng.nextInt(cols) * cell, rng.nextInt(rows) * cell);
      canvas.drawRect(at & Size(cell, cell), speck);
    }
    final deco = Scenery.byChapter[(chapter.number - 1) % Scenery.byChapter.length];
    final paint = Paint();
    // Decorations hug the edges so they never sit under the path.
    for (var y = 2; y < rows - 9; y += 12) {
      for (final left in const [true, false]) {
        final x = left ? 1 + rng.nextInt(3) : cols - deco.first.length - 1 - rng.nextInt(3);
        final oy = y + rng.nextInt(4);
        for (var r = 0; r < deco.length; r++) {
          for (var c = 0; c < deco[r].length; c++) {
            final ch = deco[r][c];
            if (ch == '.') continue;
            canvas.drawRect(
              Rect.fromLTWH((x + c) * cell, (oy + r) * cell, cell, cell),
              paint..color = pc(int.parse(ch, radix: 16)),
            );
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(SceneryPainter old) => old.chapter != chapter || old.cell != cell;
}
