import 'dart:math' as math;

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/depth/rhythm.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// One ink colour: its word, palette index and colourblind shape (symbol id).
class ClashInk {
  const ClashInk(this.word, this.palette, this.symbol);

  final String word;
  final int palette;
  final int symbol;
}

/// Red/heart, blue/drop, green/leaf, yellow/star, orange/sun, pink/flower.
const List<ClashInk> kClashInks = [
  ClashInk('RED', 5, 0),
  ClashInk('BLUE', 11, 4),
  ClashInk('GREEN', 8, 5),
  ClashInk('YELLOW', 7, 1),
  ClashInk('ORANGE', 6, 3),
  ClashInk('PINK', 13, 17),
];

class ClashTrial {
  const ClashTrial(this.word, this.ink, {this.askWord = false});

  /// The rule of this trial: tap what is written instead of its ink.
  final bool askWord;
  int get answer => askWord ? word : ink;

  /// Index into [kClashInks] for the written word and the ink it is drawn in.
  final int word;
  final int ink;

  bool get congruent => word == ink;
}

class ColorClashLevel {
  const ColorClashLevel({required this.colorCount, required this.window, required this.trials});

  final int colorCount;

  /// Seconds allowed per answer.
  final double window;
  final List<ClashTrial> trials;

  /// Whether the rule has to be shown because it is not always the ink.
  bool get showsRule => trials.any((t) => t.askWord);

  double get incongruentShare => trials.where((t) => !t.congruent).length / trials.length;
}

abstract final class ColorClashGenerator {
  static int colorsFor(int level) => level < 6 ? 3 : (level < 18 ? 4 : (level < 26 ? 5 : 6));

  /// Share of trials that ask for the word, from World 6 on.
  static double wordShare(int tier) => tier < 17 ? 0 : math.min(0.45, 0.15 + (tier - 17) * 0.02);

  static ColorClashLevel generate(LevelConfig config) {
    final level = config.tier;
    final d = config.difficulty;
    final rng = SeededRng(config.seed);
    final colors = colorsFor(level);
    final count = (12 + 8 * d).round() + (config.longer ? 8 : 0);
    final reverse = config.has(LevelModifier.reverse);
    final words = reverse ? 1.0 : wordShare(level);
    final incongruent = (count * math.min(0.9, 0.3 + 0.5 * d)).round();
    final flags = config.vary(Rhythm.values).arrange(rng, [for (var i = 0; i < count; i++) i >= count - incongruent]);
    // The rule changes from card to card, or holds for a few in a row.
    final stretch = config.vary(const [1, 3, 5], salt: 1);
    var askWord = false;
    final trials = <ClashTrial>[];
    var lastInk = -1;
    for (final (i, inc) in flags.indexed) {
      if (i % stretch == 0) askWord = words > 0 && rng.chance(words);
      var ink = rng.nextInt(colors);
      if (ink == lastInk) ink = (ink + 1 + rng.nextInt(colors - 1)) % colors;
      var word = ink;
      if (inc) word = (ink + 1 + rng.nextInt(colors - 1)) % colors;
      trials.add(ClashTrial(word, ink, askWord: askWord));
      lastInk = ink;
    }
    return ColorClashLevel(colorCount: colors, window: math.max(1.1, 3.0 - 1.7 * d) * config.pace, trials: trials);
  }
}

enum ClashPhase { ready, trial, feedback, done }

enum ClashEvent { none, trialStart, correct, wrong, timeout, finished }

/// Pure trial runner, driven by [update] (seconds) and [answer].
class ColorClashLogic {
  ColorClashLogic(this.level);

  final ColorClashLevel level;

  static const readyTime = 0.8;
  static const feedbackTime = 0.3;

  ClashPhase phase = ClashPhase.ready;
  int index = 0;
  double t = 0;
  int correct = 0;
  int wrong = 0;
  int missed = 0;
  int _reactionTotalMs = 0;
  ClashEvent lastResult = ClashEvent.none;

  ClashTrial get trial => level.trials[math.min(index, level.trials.length - 1)];
  int get total => level.trials.length;
  double get progress => index / total;
  double get timeLeft => phase == ClashPhase.trial ? (1 - t / level.window).clamp(0.0, 1.0) : 0;
  double get accuracy => correct / total;
  int? get avgReactionMs => correct == 0 ? null : (_reactionTotalMs / correct).round();

  ClashEvent update(double dt) {
    t += dt;
    switch (phase) {
      case ClashPhase.ready:
        if (t >= readyTime) return _start();
      case ClashPhase.trial:
        if (t >= level.window) {
          missed++;
          return _feedback(ClashEvent.timeout);
        }
      case ClashPhase.feedback:
        if (t >= feedbackTime) {
          index++;
          if (index >= total) {
            phase = ClashPhase.done;
            return ClashEvent.finished;
          }
          return _start();
        }
      case ClashPhase.done:
        break;
    }
    return ClashEvent.none;
  }

  /// Answers with the colour [ink].
  ClashEvent answer(int ink) {
    if (phase != ClashPhase.trial) return ClashEvent.none;
    if (ink == trial.answer) {
      correct++;
      _reactionTotalMs += (t * 1000).round();
      return _feedback(ClashEvent.correct);
    }
    wrong++;
    return _feedback(ClashEvent.wrong);
  }

  ClashEvent _start() {
    phase = ClashPhase.trial;
    t = 0;
    return ClashEvent.trialStart;
  }

  ClashEvent _feedback(ClashEvent e) {
    phase = ClashPhase.feedback;
    t = 0;
    lastResult = e;
    return e;
  }

  /// Avg reaction (ms) needed for 3 stars: 1300 ms early down to 950 ms.
  static int fastMs(double difficulty) => math.max(900, 1300 - 350 * difficulty).round();

  /// 3★: ≥90% and fast; 2★: ≥75%; 1★: ≥50%; else 0 (not cleared).
  static int stars(double accuracy, int? avgMs, double difficulty) {
    if (accuracy >= 0.9 && avgMs != null && avgMs <= fastMs(difficulty)) return 3;
    return starsHigherBetter(accuracy, 2, 0.75, 0.5).clamp(0, 2);
  }

  static int score(int correct, int? avgMs) => math.max(0, correct * 50 - ((avgMs ?? 3000) ~/ 20));
}

/// Answer-button geometry in the 180x320 canvas.
abstract final class ClashLayout {
  static const top = 196.0;

  /// Buttons per row for [count] colours.
  static int cols(int count) => count == 4 ? 2 : 3;

  static (double x, double y, double w, double h) button(int i, int count) {
    final c = cols(count);
    final rows = (count + c - 1) ~/ c;
    const gap = 6.0;
    final w = ((172 - gap * (c - 1)) / c).floorToDouble();
    final h = rows == 1 ? 56.0 : 44.0;
    final row = i ~/ c;
    final inRow = math.min(c, count - row * c);
    final left = ((180 - inRow * w - (inRow - 1) * gap) / 2).floorToDouble();
    return (left + (i % c) * (w + gap), top + row * (h + gap), w, h);
  }

  static int? hit(double x, double y, int count) {
    for (var i = 0; i < count; i++) {
      final (bx, by, w, h) = button(i, count);
      if (x >= bx && x < bx + w && y >= by && y < by + h) return i;
    }
    return null;
  }
}
