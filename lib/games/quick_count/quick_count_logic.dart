import 'dart:math' as math;

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// The crowd: animals in pairs that look alike (0-1, 2-3, 4-5, 6-7).
const int kAnimals = 8;

int lookAlikeOf(int animal) => animal ^ 1;

class CountRound {
  const CountRound({required this.target, required this.cells, required this.choices});

  /// The animal to count.
  final int target;

  /// Animal per grid cell, -1 when empty.
  final List<int> cells;

  /// Four different numbers in rising order, one of them right.
  final List<int> choices;

  int get answer => cells.where((c) => c == target).length;
  int get crowd => cells.where((c) => c >= 0).length;
}

class CountLevel {
  const CountLevel({required this.rounds, required this.flash});

  final List<CountRound> rounds;

  /// Seconds the crowd is visible.
  final double flash;
}

/// How the animals stand.
enum CrowdShape {
  loose,
  herd,
  rows,
  ring,
  corners,
  checker;

  /// Lower fills first; ties are drawn. [spot] is the middle of the herd.
  int order(int i, int spot) {
    const n = QuickCountGenerator.cols;
    final (x, y) = (i % n, i ~/ n);
    return switch (this) {
      loose => 0,
      herd => (x - spot % n).abs() + (y - spot ~/ n).abs(),
      rows => y.isOdd == spot.isOdd ? 0 : 1,
      ring => [x, y, n - 1 - x, n - 1 - y].reduce(math.min),
      corners => math.min(x, n - 1 - x) + math.min(y, n - 1 - y),
      checker => (x + y).isOdd == spot.isOdd ? 0 : 1,
    };
  }
}

abstract final class QuickCountGenerator {
  static const cols = 6;
  static const rows = 6;

  static CountLevel generate(LevelConfig c) {
    final rng = SeededRng(c.seed);
    final shape = c.vary(CrowdShape.values);
    // Now and then one animal is wanted all through the level.
    final same = c.vary(const [false, true, false], salt: 1) ? rng.nextInt(kAnimals) : null;
    final rounds = 5 + c.tier ~/ 10 + (c.longer ? 2 : 0);
    return CountLevel(
      flash: math.max(0.95, c.lerp(2.4, 1.1)) * c.pace,
      rounds: [for (var i = 0; i < rounds; i++) _round(c, rng, i / (rounds - 1), shape, same)],
    );
  }

  /// [ramp] makes later rounds of a level a little fuller.
  static CountRound _round(LevelConfig c, SeededRng rng, double ramp, CrowdShape shape, int? same) {
    final crowd = (c.lerp(6, 21) + ramp * 3).round();
    final most = (crowd * 0.55).round().clamp(3, 11);
    final answer = rng.range(math.max(2, most ~/ 2 - 1), most);
    final target = same ?? rng.nextInt(kAnimals);
    // Look-alikes join from level 9 and make up half the others by level 30.
    final alike = c.has(LevelModifier.decoys) ? 0.7 : (c.tier < 8 ? 0.0 : c.lerp(0, 0.5));
    final kinds = c.lerpInt(1, 4);
    final others = [
      for (var i = 0; i < kAnimals; i++)
        if (i ~/ 2 != target ~/ 2) i,
    ];
    rng.shuffle(others);
    final cells = List.filled(cols * rows, -1);
    final places = [for (var i = 0; i < cells.length; i++) i];
    rng.shuffle(places);
    final spot = places.first;
    final rank = [for (final (n, i) in places.indexed) (shape.order(i, spot) * 100 + n, i)]
      ..sort((a, b) => a.$1 - b.$1);
    final taken = [for (final (_, i) in rank.take(crowd)) i];
    rng.shuffle(taken);
    for (var i = 0; i < crowd; i++) {
      cells[taken[i]] = i < answer
          ? target
          : rng.chance(alike)
          ? lookAlikeOf(target)
          : others[rng.nextInt(kinds)];
    }
    // The right answer can sit anywhere among the four buttons.
    final low = math.max(0, answer - rng.nextInt(4));
    return CountRound(target: target, cells: cells, choices: [for (var i = 0; i < 4; i++) low + i]);
  }
}

enum CountPhase { ready, flash, answer, feedback, done }

enum CountEvent { none, flash, hidden, right, wrong, next, finished }

class QuickCount {
  QuickCount(this.level);

  final CountLevel level;
  CountPhase phase = CountPhase.ready;
  int index = 0;
  double t = 0;
  int correct = 0;
  int near = 0;
  int? picked;

  static const readyTime = 1.3;
  static const feedbackTime = 1.4;

  CountRound get round => level.rounds[math.min(index, level.rounds.length - 1)];

  CountEvent update(double dt) {
    t += dt;
    switch (phase) {
      case CountPhase.ready when t >= readyTime:
        phase = CountPhase.flash;
        t = 0;
        return CountEvent.flash;
      case CountPhase.flash when t >= level.flash:
        phase = CountPhase.answer;
        t = 0;
        return CountEvent.hidden;
      case CountPhase.feedback when t >= feedbackTime:
        index++;
        t = 0;
        picked = null;
        if (index >= level.rounds.length) {
          phase = CountPhase.done;
          return CountEvent.finished;
        }
        phase = CountPhase.ready;
        return CountEvent.next;
      case CountPhase.ready || CountPhase.flash || CountPhase.answer || CountPhase.feedback || CountPhase.done:
        return CountEvent.none;
    }
  }

  CountEvent answer(int n) {
    if (phase != CountPhase.answer) return CountEvent.none;
    picked = n;
    phase = CountPhase.feedback;
    t = 0;
    if (n == round.answer) {
      correct++;
      return CountEvent.right;
    }
    if ((n - round.answer).abs() == 1) near++;
    return CountEvent.wrong;
  }

  /// One off counts for half.
  double get accuracy => (correct + near * 0.5) / level.rounds.length;
  int get stars => starsHigherBetter(accuracy, 0.95, 0.75, 0.5);
  int get score => correct * 100 + near * 40;
}
