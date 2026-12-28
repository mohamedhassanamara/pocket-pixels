import 'dart:ui';

import 'package:pocket_pixels/core/pixel/mirror.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

/// Hearts, secrets and the boss bar, drawn the same way in every campaign.
class StageHud {
  StageHud({required this.secret, required this.secretGone});

  /// 7x7 or 8x8 pictures of a found and a missing secret.
  final Sprite secret;
  final Sprite secretGone;

  static final Paint _p = pixelPaint();

  static const Sprite heart = ['.55.55.', '5d55555', '5555555', '.55555.', '..555..', '...5...', '.......'];
  static const Sprite heartGone = ['.22.22.', '2112112', '2111112', '.21112.', '..212..', '...2...', '.......'];

  String? _name;
  Paragraph? _nameText;

  Paragraph _bossName(String name) {
    if (_name == name) return _nameText!;
    _name = name;
    final b = ParagraphBuilder(ParagraphStyle(fontFamily: kPixelFont, fontSize: 7, maxLines: 1))
      ..pushStyle(TextStyle(color: pc(P.white)))
      ..addText(name.toUpperCase());
    return _nameText = b.build()..layout(const ParagraphConstraints(width: 176));
  }

  /// Always the right way round, also in a mirrored stage.
  void paint(Canvas canvas, StageSim sim, {double top = 3, double bossTop = 14}) =>
      Mirror.whole(canvas, () => _paint(canvas, sim, top, bossTop));

  void _paint(Canvas canvas, StageSim sim, double top, double bossTop) {
    final atlas = SpriteAtlas.instance;
    for (var i = 0; i < sim.maxHearts; i++) {
      final x = 3.0 + (i % 8) * 8;
      final y = top + i ~/ 8 * 8;
      atlas.draw(canvas, i < sim.hearts ? heart : heartGone, x, y);
    }
    final n = sim.stage.secrets;
    for (var i = 0; i < n; i++) {
      final got = (sim.secrets | sim.run.found) >> i & 1 == 1;
      atlas.draw(canvas, got ? secret : secretGone, 178.0 - (n - i) * 9, top);
    }
    final boss = sim.boss;
    if (boss == null) return;
    final (name, left) = boss;
    canvas.drawParagraph(_bossName(name), Offset(4, bossTop));
    _p.color = pc(P.navy);
    canvas.drawRect(Rect.fromLTWH(3, bossTop + 9, 174, 6), _p);
    _p.color = pc(P.slate);
    canvas.drawRect(Rect.fromLTWH(4, bossTop + 10, 172, 4), _p);
    _p.color = pc(left > 0.5 ? P.green : (left > 0.25 ? P.orange : P.red));
    canvas.drawRect(Rect.fromLTWH(4, bossTop + 10, (172 * left.clamp(0.0, 1.0)).roundToDouble(), 4), _p);
  }
}
