import 'dart:math' as math;

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// Soft calm colours bubbles may take (palette indices).
const List<int> kBubbleColors = [10, 12, 13, 14, 11, 8]; // teal, lilac, pink, sand, blue, green

/// Symbol ids (see `Symbols.masks`) bubbles may carry.
const List<int> kBubbleGlyphs = [0, 1, 2, 4, 5, 17]; // heart, star, moon, drop, leaf, flower

const double kFieldWidth = 180;
const double kFieldHeight = 320;

/// Bubbles spawn below this line and float up to y = 0.
const double kFieldBottom = 300;

/// Where the bubbles rise.
enum BubbleStream {
  anywhere,
  columns,
  weave,
  sides,
  fountain;

  /// Place across the field, 0..1.
  double at(SeededRng rng, double time) => switch (this) {
    anywhere => rng.nextDouble(),
    columns => (rng.nextInt(5) + 0.3 + rng.nextDouble() * 0.4) / 5,
    weave => 0.5 + math.sin(time * 0.8) * 0.42 + (rng.nextDouble() - 0.5) * 0.16,
    sides => rng.chance(0.5) ? rng.nextDouble() * 0.3 : 1 - rng.nextDouble() * 0.3,
    fountain => 0.5 + (rng.nextDouble() + rng.nextDouble() - 1) * 0.4,
  };
}

class BubblePopLevel {
  const BubblePopLevel({
    required this.targetCount,
    required this.colors,
    required this.glyphs,
    required this.byGlyph,
    required this.target,
    required this.spawnEvery,
    required this.riseMin,
    required this.riseMax,
    required this.targetChance,
    required this.seed,
    this.endless = false,
    this.stream = BubbleStream.anywhere,
  });

  final BubbleStream stream;

  /// Target bubbles to pop (0 in endless).
  final int targetCount;

  /// Palette indices in play.
  final List<int> colors;

  /// Symbol ids in play.
  final List<int> glyphs;

  /// Pattern level: the target is a glyph and colours are decoration.
  /// Otherwise the target is a colour and each colour has a fixed glyph.
  final bool byGlyph;

  /// Target palette index (colour levels) or symbol id (pattern levels).
  final int target;
  final double spawnEvery;
  final double riseMin;
  final double riseMax;
  final double targetChance;
  final int seed;
  final bool endless;

  /// Glyph shown on a bubble of [color] in colour levels.
  static int glyphForColor(int color) => kBubbleGlyphs[math.max(0, kBubbleColors.indexOf(color))];
}

abstract final class BubblePopGenerator {
  /// From this tier on every level is a pattern level. From World 2 on every
  /// third level is one, too.
  static const patternFrom = 15;

  /// Endless zen runs end on their own after this long.
  static const endlessSeconds = 300.0;

  static BubblePopLevel generate(LevelConfig config) {
    final rng = SeededRng(config.seed);
    if (config.isEndless) {
      return BubblePopLevel(
        targetCount: 0,
        colors: kBubbleColors,
        glyphs: kBubbleGlyphs,
        byGlyph: false,
        target: kBubbleColors.first,
        spawnEvery: 0.7,
        riseMin: 12,
        riseMax: 20,
        targetChance: 1,
        seed: config.seed,
        endless: true,
      );
    }
    final tier = config.tier;
    final late = tier >= patternFrom;
    final byGlyph = late ? config.levelIndex % 4 != 2 : config.levelIndex >= 20 && config.levelIndex % 3 == 2;
    // Within each half the variety ramps up again, so pattern levels start gently.
    final local = late ? (tier - patternFrom) / (29 - patternFrom) : tier / (patternFrom - 1);
    final kinds = (2 + local * 3).round().clamp(2, 6);
    final colors = byGlyph ? rng.sample(kBubbleColors, 4) : rng.sample(kBubbleColors, kinds);
    final glyphs = byGlyph
        ? rng.sample(kBubbleGlyphs, kinds)
        : [for (final c in colors) BubblePopLevel.glyphForColor(c)];
    return BubblePopLevel(
      targetCount: config.lerpInt(6, 20).clamp(6, 24),
      colors: colors,
      glyphs: glyphs,
      byGlyph: byGlyph,
      target: byGlyph ? glyphs.first : colors.first,
      spawnEvery: math.max(0.5, config.lerp(0.9, 0.55)),
      riseMin: config.lerp(12, 20),
      riseMax: config.lerp(18, 30),
      targetChance: math.max(0.3, config.lerp(0.6, 0.35)),
      stream: config.vary(BubbleStream.values),
      seed: config.seed,
    );
  }

  /// Calm game: finishing is always worth 3 stars.
  static int stars() => 3;

  static int score({required int targets, required int others}) => targets * 10 + others * 2;
}

/// One pooled bubble. Mutated in place so the hot loop never allocates.
class Bubble {
  static const free = 0;
  static const alive = 1;
  static const popping = 2;

  int state = free;
  double x = 0;
  double y = 0;
  double baseX = 0;
  double size = 16;
  double speed = 0;
  double phase = 0;
  double age = 0;
  double popT = 0;
  int color = 0;
  int glyph = 0;
  bool target = false;

  double get radius => size / 2;
}

enum PopOutcome { miss, target, other }

/// Pure simulation of the bubble field: spawning, rising, popping.
class BubbleField {
  BubbleField(this.level) : _rng = SeededRng(level.seed ^ 0x5EED), pool = List.generate(capacity, (_) => Bubble());

  static const capacity = 28;
  static const popTime = 0.2;

  final BubblePopLevel level;
  final SeededRng _rng;
  final List<Bubble> pool;

  double _spawnIn = 0.2;
  int _sinceTarget = 0;
  int targetsPopped = 0;
  int otherPopped = 0;
  double time = 0;

  int get popped => targetsPopped + otherPopped;
  int get remaining => math.max(0, level.targetCount - targetsPopped);
  bool get done => level.endless ? time >= BubblePopGenerator.endlessSeconds : remaining == 0;
  double get progress => level.endless ? 0 : targetsPopped / level.targetCount;

  void update(double dt) {
    time += dt;
    for (final b in pool) {
      if (b.state == Bubble.alive) {
        b
          ..age += dt
          ..y -= b.speed * dt
          ..x = b.baseX + math.sin(b.age * 1.6 + b.phase) * 4;
        if (b.y < -b.size) b.state = Bubble.free; // drifted away, harmless
      } else if (b.state == Bubble.popping) {
        b.popT -= dt;
        if (b.popT <= 0) b.state = Bubble.free;
      }
    }
    if (done) return;
    _spawnIn -= dt;
    if (_spawnIn <= 0) {
      _spawnIn += level.spawnEvery * (0.8 + _rng.nextDouble() * 0.4);
      spawn();
    }
  }

  /// Spawns one bubble below the field. Returns false when the pool is full.
  bool spawn() {
    Bubble? b;
    for (final p in pool) {
      if (p.state == Bubble.free) {
        b = p;
        break;
      }
    }
    if (b == null) return false;
    final forceTarget = !level.endless && _sinceTarget >= 2;
    final isTarget = level.endless || forceTarget || _rng.chance(level.targetChance);
    _sinceTarget = isTarget ? 0 : _sinceTarget + 1;
    _dress(b, isTarget);
    b
      ..state = Bubble.alive
      ..size = _rng.chance(0.5) ? 16 : 12
      ..baseX = 12 + level.stream.at(_rng, time) * (kFieldWidth - 24)
      ..x = b.baseX
      ..y = kFieldBottom + 16
      ..speed = level.riseMin + _rng.nextDouble() * (level.riseMax - level.riseMin)
      ..phase = _rng.nextDouble() * math.pi * 2
      ..age = 0;
    return true;
  }

  void _dress(Bubble b, bool isTarget) {
    if (level.endless) {
      b
        ..color = _rng.pick(level.colors)
        ..glyph = BubblePopLevel.glyphForColor(b.color)
        ..target = true;
      return;
    }
    if (level.byGlyph) {
      b
        ..glyph = isTarget ? level.target : _pickOther(level.glyphs)
        ..color = _rng.pick(level.colors);
    } else {
      b
        ..color = isTarget ? level.target : _pickOther(level.colors)
        ..glyph = BubblePopLevel.glyphForColor(b.color);
    }
    b.target = isTarget;
  }

  int _pickOther(List<int> items) {
    final i = 1 + _rng.nextInt(items.length - 1);
    return items[i];
  }

  /// Half of a 44 dp touch target at the usual 2 dp per art pixel.
  static const minReach = 11.0;

  /// Pops the top-most bubble under ([px],[py]); generous hit radius.
  PopOutcome tap(double px, double py) {
    Bubble? hit;
    var best = double.infinity;
    for (final b in pool) {
      if (b.state != Bubble.alive) continue;
      final dx = px - b.x;
      final dy = py - b.y;
      final d = dx * dx + dy * dy;
      final reach = math.max(minReach, b.radius + 4);
      if (d <= reach * reach && d < best) {
        best = d;
        hit = b;
      }
    }
    if (hit == null) return PopOutcome.miss;
    hit
      ..state = Bubble.popping
      ..popT = popTime;
    if (hit.target && !done) {
      targetsPopped++;
      return PopOutcome.target;
    }
    otherPopped++;
    return PopOutcome.other;
  }
}
