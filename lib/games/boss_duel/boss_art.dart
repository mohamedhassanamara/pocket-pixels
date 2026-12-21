import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';

/// The two frames of a boss and the thing it throws.
class BossArt {
  BossArt(this.idle, this.tell, this.prop);

  /// Front-facing boss from its left half: each row ends at the centre line,
  /// so outer transparent pixels can be left out. [tell] replaces rows.
  factory BossArt.front(Sprite half, {required Map<int, String> tell, required Sprite prop}) =>
      BossArt(_mirror(half), _mirror(_patch(half, tell)), prop);

  /// Side-view boss; rows start at the left edge.
  factory BossArt.side(Sprite rows, {required Map<int, String> tell, required Sprite prop}) =>
      BossArt(_pad(rows), _pad(_patch(rows, tell)), prop);

  static const maxSize = 32;

  final Sprite idle;
  final Sprite tell;

  /// 8x8 projectile.
  final Sprite prop;

  static Sprite _patch(Sprite s, Map<int, String> rows) => [for (var i = 0; i < s.length; i++) rows[i] ?? s[i]];

  static Sprite _pad(Sprite s) => [for (final r in s) r.padRight(maxSize, '.')];

  static Sprite _mirror(Sprite half) => [
    for (final r in half)
      r.padLeft(maxSize ~/ 2, '.') + String.fromCharCodes(r.padLeft(maxSize ~/ 2, '.').codeUnits.reversed),
  ];
}
