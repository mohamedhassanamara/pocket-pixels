import 'dart:math' as math;

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/depth/rhythm.dart';
import 'package:pocket_pixels/games/game_contract.dart';

enum StimKind { good, bad, lookAlike }

class Stimulus {
  const Stimulus(this.kind, this.slot, {this.reverse = false});

  /// In a reversed level everything but the smiley is to be tapped.
  final bool reverse;

  final StimKind kind;

  /// Index into the slot grid ([GoNoGoLayout]).
  final int slot;

  bool get isGo => (kind == StimKind.good) != reverse;
}

class GoNoGoLevel {
  const GoNoGoLevel({required this.window, required this.gap, required this.stimuli, this.reverse = false});

  final bool reverse;

  /// Seconds a stimulus stays up.
  final double window;

  /// Seconds between stimuli.
  final double gap;
  final List<Stimulus> stimuli;

  int get goCount => stimuli.where((s) => s.isGo).length;
  int get lookAlikeCount => stimuli.where((s) => s.kind == StimKind.lookAlike).length;
}

/// Where the critters turn up.
enum CritterPath {
  anywhere,

  /// Left and right in turns.
  sides,

  /// Hole after hole, with a leap now and then.
  parade,

  /// Around the edge.
  rim,

  /// Close to the last one.
  near;

  int next(SeededRng rng, int last) {
    const cols = GoNoGoLayout.cols;
    const slots = GoNoGoLayout.slots;
    if (this == parade && last >= 0 && rng.chance(0.8)) return (last + 1) % slots;
    final open = [
      for (var s = 0; s < slots; s++)
        if (s != last &&
            switch (this) {
              anywhere || parade => true,
              sides => s % cols == (last < 0 || last % cols != 0 ? 0 : cols - 1),
              rim => s % cols != 1 || s < cols || s >= slots - cols,
              near => last < 0 || (s % cols - last % cols).abs() <= 1 && (s ~/ cols - last ~/ cols).abs() <= 1,
            })
          s,
    ];
    return rng.pick(open);
  }
}

abstract final class GoNoGoGenerator {
  /// Share of no-go stimuli that are look-alikes (none before level 10).
  static double lookAlikeShareFor(int level) => level < 10 ? 0 : math.min(0.75, 0.3 + (level - 10) * 0.025);

  static GoNoGoLevel generate(LevelConfig config) {
    final level = config.tier;
    final d = config.difficulty;
    final reverse = config.has(LevelModifier.reverse);
    final rng = SeededRng(config.seed);
    final count = (16 + 10 * d).round() + (config.longer ? 10 : 0);
    final noGo = (count * (0.25 + 0.15 * d)).round();
    // The smileys go first, then the others; reversed, the others are the many.
    final smileys = reverse ? noGo : count - noGo;
    final others = count - smileys;
    final kinds = <StimKind>[
      for (var i = 0; i < smileys; i++) StimKind.good,
      for (var i = 0; i < others; i++) StimKind.bad,
    ];
    final lookShare = config.has(LevelModifier.decoys) ? 1.0 : lookAlikeShareFor(level);
    var looks = (others * lookShare).round();
    for (var i = smileys; i < count && looks > 0; i++, looks--) {
      kinds[i] = StimKind.lookAlike;
    }
    final order = config.vary(Rhythm.values).arrange(rng, kinds);
    kinds.setAll(0, order);
    final path = config.vary(CritterPath.values, salt: 1);
    // Start with a go so the first round teaches the target.
    final firstGo = kinds.indexWhere((k) => (k == StimKind.good) != reverse);
    final go = kinds[firstGo];
    kinds[firstGo] = kinds[0];
    kinds[0] = go;
    final stimuli = <Stimulus>[];
    var last = -1;
    for (final k in kinds) {
      final slot = path.next(rng, last);
      stimuli.add(Stimulus(k, slot, reverse: reverse));
      last = slot;
    }
    return GoNoGoLevel(
      window: math.max(0.5, 1.4 - 0.85 * d) * (config.has(LevelModifier.swift) ? 0.88 : 1),
      gap: 0.55 - 0.25 * d,
      stimuli: stimuli,
      reverse: reverse,
    );
  }
}

enum GoPhase { ready, gap, show, done }

enum GoEvent { none, show, hit, falseAlarm, miss, reject, finished }

/// Pure go/no-go runner driven by [update] (seconds) and [tap].
class GoNoGoLogic {
  GoNoGoLogic(this.level);

  final GoNoGoLevel level;
  static const readyTime = 0.8;

  GoPhase phase = GoPhase.ready;
  int index = 0;
  double t = 0;
  int hits = 0;
  int misses = 0;
  int falseAlarms = 0;
  int rejections = 0;
  int _reactionTotalMs = 0;

  int get total => level.stimuli.length;
  Stimulus get current => level.stimuli[math.min(index, total - 1)];
  bool get showing => phase == GoPhase.show;
  double get progress => index / total;
  double get timeLeft => showing ? (1 - t / level.window).clamp(0.0, 1.0) : 0;
  double get accuracy => (hits + rejections) / total;
  int? get avgReactionMs => hits == 0 ? null : (_reactionTotalMs / hits).round();

  GoEvent update(double dt) {
    t += dt;
    switch (phase) {
      case GoPhase.ready:
        if (t >= readyTime) return _show();
      case GoPhase.gap:
        if (t >= level.gap) {
          if (index >= total) {
            phase = GoPhase.done;
            return GoEvent.finished;
          }
          return _show();
        }
      case GoPhase.show:
        if (t >= level.window) {
          final go = current.isGo;
          go ? misses++ : rejections++;
          _next();
          return go ? GoEvent.miss : GoEvent.reject;
        }
      case GoPhase.done:
        break;
    }
    return GoEvent.none;
  }

  /// Tap on the current stimulus.
  GoEvent tap() {
    if (!showing) return GoEvent.none;
    final go = current.isGo;
    if (go) {
      hits++;
      _reactionTotalMs += (t * 1000).round();
    } else {
      falseAlarms++;
    }
    _next();
    return go ? GoEvent.hit : GoEvent.falseAlarm;
  }

  GoEvent _show() {
    phase = GoPhase.show;
    t = 0;
    return GoEvent.show;
  }

  void _next() {
    index++;
    phase = GoPhase.gap;
    t = 0;
  }

  /// 3★ ≥ 95% correct, 2★ ≥ 85%, 1★ ≥ 60%, else not cleared.
  static int stars(double accuracy) => starsHigherBetter(accuracy, 0.95, 0.85, 0.6);

  static int score(int hits, int rejections, int falseAlarms, int? avgMs) =>
      math.max(0, hits * 40 + rejections * 30 - falseAlarms * 30 - ((avgMs ?? 1500) ~/ 25));
}

/// Slot grid where stimuli appear: 3 columns x 4 rows of 56x64 cells.
abstract final class GoNoGoLayout {
  static const cols = 3;
  static const rows = 4;
  static const int slots = cols * rows;
  static const cellW = 56.0;
  static const cellH = 64.0;
  static const left = 6.0;
  static const top = 50.0;

  /// Sprite is 12x12 drawn at 2x; the hit box is 40x40 around it.
  static const spriteSize = 24.0;
  static const hitSize = 40.0;

  static (double x, double y) center(int slot) =>
      (left + (slot % cols) * cellW + cellW / 2, top + (slot ~/ cols) * cellH + cellH / 2);

  static bool hits(int slot, double x, double y) {
    final (cx, cy) = center(slot);
    return (x - cx).abs() <= hitSize / 2 && (y - cy).abs() <= hitSize / 2;
  }
}
