import 'dart:math' as math;

import 'package:pocket_pixels/games/adventure/mine_runner/runner_hero.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_map.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_sim.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

import '../../helpers/stable_hash.dart';

/// Every choice a player has: press, hold, let go, slide.
const List<RunnerInput> _inputs = [
  RunnerInput.none,
  RunnerInput(jump: true, hold: true),
  RunnerInput(hold: true),
  RunnerInput(slide: true, low: true),
  RunnerInput(low: true),
];

class _Way {
  _Way(this.input, this.before);

  final int input;
  final _Way? before;
}

/// Searches many ways through a map at once, step by step. A way ends when it
/// is hurt. Returns the inputs of one way that reaches the end with every
/// fossil, or where the last way ended. Keeps at most [beam] ways: dropping some can only
/// miss a way, never invent one.
(String?, List<int>) search(RunnerMap map, double speed, int beam) {
  // The runner, the fossils it has, the button it holds and how it got there.
  var ways = <(RunnerHero, int, int, _Way?)>[(RunnerHero(map), 0, 0, null)];
  final end = (map.length - 8) * kMine;
  var deepest = 0.0;
  for (var n = 0; ; n++) {
    final x = ways.first.$1.x;
    if (x > end) {
      final plan = <int>[];
      for (var w = ways.first.$4; w != null; w = w.before) {
        plan.add(w.input);
      }
      return (null, plan.reversed.toList());
    }
    deepest = x;
    // Fossils that lie behind must have been picked up.
    var must = 0;
    for (final (i, f) in map.fossils.indexed) {
      if ((f.$1 + 2) * kMine < x) must |= 1 << i;
    }
    final next = <int, (RunnerHero, int, int, _Way?)>{};
    // New decisions every fourth step, as a hand would.
    final choices = n % 4 == 0 ? const [0, 1, 2, 3, 4] : const [-1];
    for (final (h, got, held, way) in ways) {
      for (final k in choices) {
        final input = _inputs[k < 0 ? held : k];
        final c = RunnerHero(map)..copyFrom(h);
        final t = c.step(speed, input);
        if (t.hurt || t.fell) continue;
        final now = got | RunnerSim.fossilsAt(map, c);
        if (now & must != must) continue;
        final keeps = input.hold ? 2 : (input.low ? 4 : 0);
        next.putIfAbsent((c.key * 8 + keeps) * 16 + now, () => (c, now, keeps, _Way(k < 0 ? held : k, way)));
      }
    }
    if (next.isEmpty) return ('stopped at column ${(deepest / kMine).round()}', const []);
    final all = next.values.toList();
    ways = all.length <= beam ? all : [for (var i = 0; i < beam; i++) all[i * all.length ~/ beam]];
  }
}

/// The same choices as buttons.
const List<StagePad> kPads = [
  StagePad.none,
  StagePad(held: 1, pressed: 1),
  StagePad(held: 1),
  StagePad(held: 2, pressed: 2),
  StagePad(held: 2),
];

/// Looks at what comes and jumps or slides in time, as a person would.
class RunnerPlayer {
  int _hold = 0;
  int _low = 0;

  StagePad next(RunnerSim s) {
    final b = s.fight!;
    if (_hold > 0) {
      _hold--;
      return kPads[2];
    }
    if (_low > 0) {
      _low--;
      return kPads[4];
    }
    for (final h in b.hazards) {
      final left = (h.x - h.wide - RunnerSim.heroScreen - 8) / -h.vx * 60;
      if (left < -20 || left > 60) continue;
      final over = 12 + h.wide * 2 / -h.vx * 60;
      final up = h.wave == 0 ? 0 : h.upIn((left + over / 2).round());
      if (h.bottom + up > 11) {
        if (left < 6) {
          _low = over.round() + 6;
          return kPads[3];
        }
      } else if (left < 9 && s.hero.grounded) {
        _hold = h.top + up > 20 ? 26 : 16;
        return kPads[1];
      }
    }
    final c = (s.hero.x / kMine).floor();
    if (s.hero.grounded && !s.map.solid(c + 1, kFloor)) {
      _hold = 24;
      return kPads[1];
    }
    for (final o in b.sparks) {
      if (!o.thrown && o.up > 20 && o.x < 72 && o.x > 60 && s.hero.grounded) {
        _hold = 10;
        return kPads[1];
      }
    }
    return StagePad.none;
  }
}

/// Plays a run with everything in it: gems that make faster, sleeping buttons,
/// limits. Tries many ways at once on copies of the stage and hands over to
/// [RunnerPlayer] when a boss comes. Returns the pads of a run without a hit.
class RunnerBot {
  RunnerBot(this.run, {this.beam = 30});

  final StageRun run;
  final int beam;
  String stuck = '';

  /// Steps between two decisions, as in [search].
  static const int every = 4;

  List<StagePad>? play() => _play(beam) ?? _play(beam * 3) ?? _play(beam * 8);

  List<StagePad>? _play(int beam) {
    final rule = run.rule;
    var ways = <(RunnerSim, int, _Way?)>[(RunnerSim(run), 0, null)];
    while (true) {
      for (final (sim, _, way) in ways) {
        if (!sim.won && sim.fight == null) continue;
        final keys = <int>[];
        for (var w = way; w != null; w = w.before) {
          keys.add(w.input);
        }
        final pads = [
          for (final k in keys.reversed) ...[
            kPads[k],
            for (var i = 1; i < every; i++) kPads[k == 1 || k == 3 ? k + 1 : k],
          ],
        ];
        final player = RunnerPlayer();
        while (!sim.won && !sim.failed && sim.hits == 0) {
          final p = player.next(sim);
          pads.add(p);
          sim
            ..advance(p)
            ..cues.clear();
        }
        if (sim.won) return pads;
        stuck = 'hurt by the boss: ${sim.fight?.attack.name}';
        return null;
      }
      final next = <int, (RunnerSim, int, _Way?)>{};
      for (final (sim, _, way) in ways) {
        for (var k = 0; k < kPads.length; k++) {
          if (kPads[k].held & rule.banned != 0) continue;
          final c = RunnerSim.copy(sim);
          for (var i = 0; i < every && c.hits == 0 && !c.failed; i++) {
            c
              ..advance(kPads[i > 0 && (k == 1 || k == 3) ? k + 1 : k])
              ..cues.clear();
          }
          if (c.hits > 0 || c.failed || _missed(c)) continue;
          final keeps = kPads[k].held;
          next.putIfAbsent(
            stableHash([c.hero.key, keeps, c.secrets, (c.hero.x / 2).round(), (c.dash * 12).round(), _tally(c)]),
            () => (c, keeps, _Way(k, way)),
          );
        }
      }
      if (next.isEmpty) {
        stuck = 'stopped at column ${(ways.first.$1.hero.x / kMine).round()} of ${ways.first.$1.map.length}';
        return null;
      }
      final all = next.values.toList()..sort((a, b) => _worth(b.$1).compareTo(_worth(a.$1)));
      // Half of them the best, the other half from all over the rest.
      final top = math.min(all.length, beam ~/ 2);
      final rest = all.length - top;
      ways = all.length <= beam
          ? all
          : [...all.take(top), for (var i = 0; i < beam - top; i++) all[top + i * rest ~/ (beam - top)]];
    }
  }

  /// Whether a fossil that is needed lies behind.
  bool _missed(RunnerSim s) =>
      run.rule.allSecrets &&
      s.map.fossils.indexed.any((f) => (f.$2.$1 + 2) * kMine < s.hero.x && s.secrets >> f.$1 & 1 == 0);

  int _tally(RunnerSim s) => stableHash([
    for (final k in run.rule.most.keys) s.counts[k],
    for (final MapEntry(:key, :value) in run.rule.least.entries) math.min(value, s.counts[key]!),
  ]);

  double _worth(RunnerSim s) {
    var w = s.hero.x + (s.dashes ? s.dash * 60 : 0);
    for (final k in run.rule.most.keys) {
      w -= s.counts[k]! * 40;
    }
    for (final MapEntry(:key, :value) in run.rule.least.entries) {
      w += math.min(value, s.counts[key]!) * 200;
    }
    return w;
  }
}
