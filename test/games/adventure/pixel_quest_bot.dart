import 'dart:collection';
import 'dart:math' as math;

import 'package:pocket_pixels/games/adventure/pixel_quest/quest_boss.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_hero.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_map.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_sim.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

import '../../helpers/campaign_harness.dart';
import '../../helpers/stable_hash.dart';

/// How the bot got somewhere: the pad of one decision, and the one before it.
class _Trail {
  _Trail(this.pad, this.before);

  final StagePad pad;
  final _Trail? before;
}

/// One of many runs that go on side by side.
class _Way {
  _Way(this.sim, this.held, this.trail);

  final QuestSim sim;
  final int held;
  final _Trail? trail;
  double worth = 0;
}

/// Plays a stage by trying many ways at once with the real rules, step by
/// step, and keeping the best ones. All ways are at the same moment, so the
/// first one to ring the bell is close to the fastest there is. A way ends
/// where Dot is hurt, unless [mayHurt].
///
/// Dropping ways can only miss a route, never invent one: what comes back is
/// a list of pads to be played on a fresh stage.
class QuestBot {
  QuestBot({
    this.beam = 80,
    this.coins = false,
    this.perJump = 0,
    this.sparks = false,
    this.mayHurt = false,
    this.gems = 0,
    this.pops = 0,
    this.limit = 7200,
  });

  /// Ways kept after every decision.
  final int beam;

  /// Fetches every star coin.
  final bool coins;

  /// What a jump costs, in pixels of way.
  final double perJump;

  /// Whether it throws sparks.
  final bool sparks;
  final bool mayHurt;

  /// Small coins to pick up and creatures to pop on the way.
  final int gems;
  final int pops;

  /// Steps after which it gives up.
  final int limit;

  /// Steps between two decisions, about as quick as a thumb.
  static const int every = 4;

  /// Where the last search got to, for the message of a failed test.
  String stuck = '';

  /// The pads that win [sim], or null. Looks harder when a quick look fails.
  List<StagePad>? play(QuestSim sim) => _search(sim, beam) ?? _search(sim, beam * 3) ?? _search(sim, beam * 8);

  List<StagePad>? _search(QuestSim sim, int beam) {
    var ways = [_Way(QuestSim.copy(sim), 0, null)];
    for (var n = 0; n < limit; n += every) {
      final next = <int, _Way>{};
      for (final w in ways) {
        final s = w.sim;
        final busy = s.bellRung >= 0 || s.fight?.mode == BossMode.beaten;
        for (final x in busy ? const [0.0] : const [1.0, 0.0, -1.0]) {
          for (final held in busy ? const [0] : (sparks ? const [0, 1, 2, 3] : const [0, 1])) {
            final banned = held & s.run.rule.banned;
            if (banned != 0) continue;
            final c = QuestSim.copy(s);
            final first = StagePad(x: x, held: held, pressed: held & ~w.held);
            final rest = StagePad(x: x, held: held);
            var ok = true;
            for (var i = 0; ok && i < every; i++) {
              c
                ..advance(i == 0 ? first : rest)
                ..cues.clear();
              if (c.won) {
                final pads = <StagePad>[first, for (var k = 0; k < i; k++) rest];
                final back = <StagePad>[];
                for (var t = w.trail; t != null; t = t.before) {
                  back.add(t.pad);
                }
                return [
                  for (final p in back.reversed) ...[p, for (var k = 1; k < every; k++) StagePad(x: p.x, held: p.held)],
                  ...pads,
                ];
              }
              ok = !c.failed && (mayHurt ? c.falls == sim.falls : c.hits == sim.hits);
            }
            if (!ok) continue;
            final way = _Way(c, held, _Trail(first, w.trail))..worth = _worth(c);
            final key = _key(c, held);
            final old = next[key];
            if (old == null || old.worth < way.worth) next[key] = way;
          }
        }
      }
      if (next.isEmpty) {
        stuck = 'no way on at ${_place(ways.first.sim)}';
        return null;
      }
      ways = _keep(next.values.toList(), beam);
    }
    stuck = 'out of time at ${_place(ways.first.sim)}';
    return null;
  }

  static String _place(QuestSim s) =>
      'column ${(s.body.cx / kTile).round()} of ${s.map.width}, row ${(s.body.bottom / kTile).round()}, '
      'stars ${s.secrets}, boss ${s.fight?.hp} ${s.fight?.attack.name}, step ${s.frame}';

  int _key(QuestSim s, int held) {
    final b = s.body;
    final h = s.hero;
    return stableHash([
      (b.x / 2).round(),
      (b.y / 3).round(),
      (b.vx / 16).round(),
      (b.vy / 30).round(),
      h.grounded || s.riding != null,
      h.rising,
      h.buffer > 0,
      held & 1,
      s.secrets,
      s.pops,
      if (s.fight == null) 0 else s.fight!.hp * 32 + s.fight!.attack.index,
      if (s.fight == null) 0 else (s.fight!.x / 4).round() * 8 + s.fight!.mode.index,
      s.hits * 1000 + (gems > 0 ? s.coins : 0),
      if (perJump > 0) s.jumps else 0,
    ]);
  }

  double _worth(QuestSim s) {
    final b = s.body;
    var w = b.cx - s.jumps * perJump + math.min(s.coins, gems) * 40 + math.min(s.pops, pops) * 160 - s.hits * 60;
    // Falling into a pit: no use keeping many of these.
    if (b.bottom > QuestSim.floorY + 4) w -= 500;
    if (coins) {
      for (final (i, (x, y)) in s.stars.indexed) {
        if (s.secrets >> i & 1 == 1) {
          w += 9000;
        } else {
          final dx = ((x + 0.5) * kTile - b.cx).abs();
          final dy = ((y + 0.5) * kTile - b.cy).abs();
          return w - b.cx - dx - dy * 0.6;
        }
      }
    }
    final f = s.fight;
    if (f == null) return w;
    w = 100000 - f.hp * 1000 - s.jumps * perJump - s.hits * 60;
    // Close to a dizzy boss, and above it.
    if (f.weak) return w + 300 - f.timer - (f.x - b.cx).abs() * 2 - (b.bottom > f.y - QuestBoss.tall ? 12 : 0);
    if (f.mode == BossMode.hit || f.mode == BossMode.beaten) return w + 400;
    // Otherwise a little room is good.
    return w + math.min(50, (f.x - b.cx).abs()) * 0.2;
  }

  /// The best ways, but not too many from the same place.
  List<_Way> _keep(List<_Way> all, int beam) {
    all.sort((a, b) => b.worth.compareTo(a.worth));
    if (all.length <= beam) return all;
    final full = <int, int>{};
    final out = <_Way>[];
    final room = math.max(3, beam ~/ 16);
    void take(_Way w, int most) {
      if (out.length >= most) return;
      final b = w.sim.body;
      final cell = stableHash([(b.cx / 14).floor(), (b.cy / 22).floor(), w.sim.secrets, w.sim.fight?.hp]);
      final n = full[cell] = (full[cell] ?? 0) + 1;
      if (n <= room) out.add(w);
    }

    // Some places are for those who still stand and wait, say for a ferry.
    bool stands(_Way w) => w.sim.hero.grounded || w.sim.riding != null;
    for (final w in all.where(stands)) {
      take(w, beam ~/ 3);
    }
    for (final w in all.where((w) => !stands(w))) {
      take(w, beam);
    }
    for (final w in all.where(stands).skip(beam ~/ 3)) {
      take(w, beam);
    }
    return out;
  }
}

/// Plays [pads] on [sim].
void replay(QuestSim sim, List<StagePad> pads) {
  for (final p in pads) {
    sim
      ..advance(p)
      ..cues.clear();
  }
}

/// Finds every tile the hero can touch, using the real movement code. From
/// each standing place it tries walks and jumps of several strengths.
Set<(int, int)> explore(QuestMap map) {
  final seen = <(int, int)>{};
  final touched = <(int, int)>{};
  final queue = Queue<(double, double)>()..add((3 * kTile, (QuestMap.height - 2) * kTile));
  final hero = QuestHero(map, trackFloors: true);
  while (queue.isNotEmpty) {
    final (x, feet) = queue.removeFirst();
    if (!seen.add(((x / 5).round(), feet.round()))) continue;
    for (final dir in const [-1.0, 1.0]) {
      for (final runUp in const [0, 5, 11]) {
        for (final hold in const [-1, 2, 9, 60]) {
          if (hold < 0 && runUp > 0) continue;
          for (final turn in hold == 60 ? const [999, 26, 40] : const [999]) {
            hero
              ..place(x, feet)
              ..grounded = true;
            for (var i = 0; i < 150; i++) {
              final jump = hold >= 0 && i >= runUp && i <= runUp + hold;
              final air = i - runUp;
              final t = hero.step(
                StagePad(
                  x: hold >= 0 && air >= turn ? -dir : dir,
                  held: jump ? 1 : 0,
                  pressed: hold >= 0 && i == runUp ? 1 : 0,
                ),
              );
              if (t.spikes || t.fell) break;
              final b = hero.body;
              for (var ty = (b.y / kTile).floor(); ty <= ((b.bottom - 1) / kTile).floor(); ty++) {
                for (var tx = (b.x / kTile).floor(); tx <= ((b.right - 1) / kTile).floor(); tx++) {
                  touched.add((tx, ty));
                }
              }
              if (hero.grounded && i > runUp + 1 && (hold >= 0 || i > 6)) {
                queue.add((b.x, b.bottom));
                break;
              }
            }
          }
        }
      }
    }
  }
  return touched;
}

/// Stand, jump at any moment, run either way, and mixes of these.
final List<Tactic> kDodges = [
  (i) => StagePad.none,
  for (final dir in const [-1.0, 1.0]) (i) => StagePad(x: dir),
  for (final dir in const [0.0, -1.0, 1.0])
    for (var at = 60; at < 200; at += 5)
      for (final gap in const [999, 52])
        (i) {
          final k = i - at;
          final press = k >= 0 && k % gap == 0;
          return StagePad(x: k < 0 ? 0 : dir, held: k >= 0 && k % gap < 26 ? 1 : 0, pressed: press ? 1 : 0);
        },
  for (final dir in const [-1.0, 1.0])
    for (final len in const [16, 30, 44])
      for (var at = 70; at < 190; at += 20) (i) => StagePad(x: i >= at && i < at + len ? dir : 0),
  for (final dir in const [-1.0, 1.0])
    for (final len in const [22, 34])
      for (var at = 70; at < 150; at += 16) (i) => StagePad(x: i >= at && (i - at) % 130 < len ? dir : 0),
];

/// The bot for the rule of a challenge room.
QuestBot botFor(StageRule rule) => QuestBot(
  coins: rule.allSecrets,
  sparks: rule.banned & 1 != 0,
  perJump: rule.most.containsKey('jumps') ? 60 : 0,
  gems: rule.least['coins'] ?? 0,
  pops: rule.least['pops'] ?? 0,
);
