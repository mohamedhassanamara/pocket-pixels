import 'dart:math' as math;

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// The room is a grid of places: wall rows on top, floor rows below.
const int kRoomCols = 5;
const int kWallRows = 2;
const int kFloorRows = 3;
const int kWallPlaces = kRoomCols * kWallRows;
const int kPlaces = kRoomCols * (kWallRows + kFloorRows);

/// Object ids: 0..7 hang on the wall, 8..19 stand on the floor.
const int kWallObjects = 8;
const int kFloorObjects = 12;

enum ShiftKind { move, vanish, swap }

/// One change. Tapping any of its [places] finds it.
class RoomChange {
  const RoomChange(this.kind, this.places);

  final ShiftKind kind;

  /// move: old and new place; vanish: the place it left; swap: both places.
  final List<int> places;
}

class RoomRound {
  const RoomRound({required this.before, required this.after, required this.changes});

  /// Object id per place, or -1 when empty. No object appears twice.
  final List<int> before;
  final List<int> after;
  final List<RoomChange> changes;
}

class RoomShiftLevel {
  const RoomShiftLevel({required this.rounds, required this.lookSeconds});

  final List<RoomRound> rounds;
  final double lookSeconds;

  int get totalChanges => rounds.fold(0, (s, r) => s + r.changes.length);
}

/// What goes on in the rooms of a level.
enum RoomCase {
  mixed(ShiftKind.values),
  movers([ShiftKind.move]),
  thief([ShiftKind.vanish]),
  traders([ShiftKind.swap]),
  removal([ShiftKind.move, ShiftKind.vanish]);

  RoomCase(this.kinds);

  final List<ShiftKind> kinds;
}

abstract final class RoomShiftGenerator {
  static int roundsFor(int level) => level < 10 ? 3 : (level < 20 ? 4 : 5);

  static int changesFor(int level) {
    if (level >= 32) return 5;
    if (level < 6) return 1;
    if (level < 15) return 2;
    if (level < 24) return 3;
    return 4;
  }

  static int objectsFor(LevelConfig config) =>
      (config.lerpInt(4, 14) + (config.has(LevelModifier.decoys) ? 3 : 0)).clamp(4, 16);

  /// Swaps join in at level 5.
  static const swapsFrom = 4;

  static RoomShiftLevel generate(LevelConfig config) {
    final rng = SeededRng(config.seed);
    final level = config.tier;
    final swaps = level >= swapsFrom;
    final kinds = [
      for (final k in config.vary(RoomCase.values).kinds)
        if (swaps || k != ShiftKind.swap) k,
    ];
    // Bare walls, an even room or bare floors.
    final wall = config.vary(const [0.4, 0.25, 0.5], salt: 1);
    return RoomShiftLevel(
      lookSeconds: config.lerp(6, 4.5) * config.pace,
      rounds: [
        for (var i = 0; i < roundsFor(level) + (config.longer ? 1 : 0); i++)
          _round(
            rng,
            objectsFor(config),
            changesFor(level),
            kinds: kinds.isEmpty ? const [ShiftKind.move] : kinds,
            wall: wall,
          ),
      ],
    );
  }

  static RoomRound _round(
    SeededRng rng,
    int objects,
    int changeCount, {
    required List<ShiftKind> kinds,
    required double wall,
  }) {
    final onWall = (objects * wall).round().clamp(1, kWallObjects);
    final before = List.filled(kPlaces, -1);
    _furnish(rng, before, 0, kWallPlaces, 0, kWallObjects, onWall);
    _furnish(rng, before, kWallPlaces, kPlaces, kWallObjects, kFloorObjects, objects - onWall);
    final after = [...before];
    final used = <int>{};
    final changes = <RoomChange>[];
    while (changes.length < changeCount) {
      final from = rng.pick([
        for (var p = 0; p < kPlaces; p++)
          if (before[p] >= 0 && !used.contains(p)) p,
      ]);
      final kind = rng.pick(kinds);
      final places = [from];
      if (kind != ShiftKind.vanish) {
        // Things stay on their wall or floor, and no place is used twice.
        final options = [
          for (var p = 0; p < kPlaces; p++)
            if (p != from &&
                !used.contains(p) &&
                (p < kWallPlaces) == (from < kWallPlaces) &&
                (before[p] >= 0) == (kind == ShiftKind.swap))
              p,
        ];
        if (options.isEmpty) continue;
        places.add(rng.pick(options));
      }
      after[from] = places.length > 1 ? before[places[1]] : -1;
      if (places.length > 1) after[places[1]] = before[from];
      used.addAll(places);
      changes.add(RoomChange(kind, places));
    }
    return RoomRound(before: before, after: after, changes: changes);
  }

  static void _furnish(SeededRng rng, List<int> room, int from, int to, int firstId, int ids, int count) {
    final places = rng.sample([for (var p = from; p < to; p++) p], count);
    final things = rng.sample([for (var i = 0; i < ids; i++) firstId + i], count);
    for (var i = 0; i < count; i++) {
      room[places[i]] = things[i];
    }
  }
}

enum RoomPhase { look, dark, answer, reveal, done }

enum RoomTap { ignored, found, wrong, roundOver }

/// Pure rules and clock: look, lights out, tap the changes, reveal.
class RoomShiftLogic {
  RoomShiftLogic(this.level) : found = List.filled(level.rounds.first.changes.length, false);

  static const darkSeconds = 1.0;
  static const answerSeconds = 30.0;
  static const revealSeconds = 1.6;

  /// Wrong taps before a round is revealed.
  static const maxWrong = 3;

  final RoomShiftLevel level;
  int roundIndex = 0;
  RoomPhase phase = RoomPhase.look;
  double phaseTime = 0;

  /// Per change of the current round.
  List<bool> found;

  /// Places tapped by mistake this round.
  final Set<int> wrongPlaces = {};
  int foundTotal = 0;
  int wrongTotal = 0;
  int missedTotal = 0;

  RoomRound get round => level.rounds[roundIndex];
  int get foundHere => found.where((f) => f).length;
  int get mistakes => wrongTotal + missedTotal;
  bool get showsAfter => phase == RoomPhase.answer || phase == RoomPhase.reveal || phase == RoomPhase.done;
  double get progress => (roundIndex + (phase.index >= RoomPhase.reveal.index ? 1 : 0)) / level.rounds.length;

  double get phaseLength => switch (phase) {
    RoomPhase.look => level.lookSeconds,
    RoomPhase.dark => darkSeconds,
    RoomPhase.answer => answerSeconds,
    RoomPhase.reveal => revealSeconds,
    RoomPhase.done => double.infinity,
  };

  /// Advances the clock; returns true when the phase changed.
  bool update(double dt) {
    phaseTime += dt;
    if (phaseTime < phaseLength) return false;
    switch (phase) {
      case RoomPhase.look:
        _enter(RoomPhase.dark);
      case RoomPhase.dark:
        _enter(RoomPhase.answer);
      case RoomPhase.answer:
        _reveal();
      case RoomPhase.reveal:
        if (roundIndex == level.rounds.length - 1) {
          _enter(RoomPhase.done);
        } else {
          roundIndex++;
          found = List.filled(round.changes.length, false);
          wrongPlaces.clear();
          _enter(RoomPhase.look);
        }
      case RoomPhase.done:
        break;
    }
    return true;
  }

  void _enter(RoomPhase next) {
    phase = next;
    phaseTime = 0;
  }

  void _reveal() {
    missedTotal += found.length - foundHere;
    _enter(RoomPhase.reveal);
  }

  /// Index of the change that touches [place], or -1.
  int changeAt(int place) => round.changes.indexWhere((c) => c.places.contains(place));

  RoomTap tap(int place) {
    if (phase != RoomPhase.answer || place < 0 || place >= kPlaces) return RoomTap.ignored;
    final change = changeAt(place);
    if (change < 0) {
      if (!wrongPlaces.add(place)) return RoomTap.ignored;
      wrongTotal++;
      if (wrongPlaces.length >= maxWrong) _reveal();
      return RoomTap.wrong;
    }
    if (found[change]) return RoomTap.ignored;
    found[change] = true;
    foundTotal++;
    if (foundHere < found.length) return RoomTap.found;
    _reveal();
    return RoomTap.roundOver;
  }

  /// Longest a level can take, in seconds.
  static double longest(RoomShiftLevel level) =>
      level.rounds.length * (level.lookSeconds + darkSeconds + answerSeconds + revealSeconds);

  /// Mistakes are wrong taps plus changes not found. Finding fewer than half of
  /// the changes does not clear the level. [slips] are forgiven for 3 stars.
  static int stars({
    required int found,
    required int total,
    required int mistakes,
    required int rounds,
    int slips = 1,
  }) {
    if (found * 2 < total) return 0;
    return starsLowerBetter(mistakes, slips, rounds);
  }

  static int score({required int found, required int mistakes}) => math.max(0, found * 100 - mistakes * 25);
}
