import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/rune_gate/rune_gate_levels.dart';

/// What can be pushed around.
enum StoneKind {
  /// A plain boulder. Holds plates down and blocks light.
  boulder,

  /// Sliding mirrors with a fixed slant, `/` and `\`.
  slantUp,
  slantDown,
}

/// A parsed Rune Gate board. See `rune_gate_levels.dart` for the map legend.
class RuneLevel {
  RuneLevel._(this.width, this.height, this._map, this.optimalMoves) {
    for (var i = 0; i < _map.length; i++) {
      switch (_map[i]) {
        case '@':
          start = i;
        case 'G':
          gate = i;
        case '#':
          walls.add(i);
        case 'o':
          stoneStart.add(i);
          stoneKinds.add(StoneKind.boulder);
        case 'z':
          stoneStart.add(i);
          stoneKinds.add(StoneKind.slantUp);
        case 's':
          stoneStart.add(i);
          stoneKinds.add(StoneKind.slantDown);
        case '/':
          turners.add(i);
        case r'\':
          turnerStart |= 1 << turners.length;
          turners.add(i);
        case '^' || '>' || 'v' || '<':
          lamps[i] = '^>v<'.indexOf(_map[i]);
        case '*':
          crystals.add(i);
        case 'a' || 'b' || 'c':
          plates[i] = 'abc'.indexOf(_map[i]);
        case '1' || '2' || '3':
          levers[i] = int.parse(_map[i]) - 1;
        case 'A' || 'B' || 'C':
          doors[i] = 'ABC'.indexOf(_map[i]);
        case 'D' || 'E' || 'F':
          doors[i] = 'DEF'.indexOf(_map[i]);
          startsOpen.add(i);
      }
    }
    _solid = [
      for (var i = 0; i < _map.length; i++)
        walls.contains(i) ||
            turners.contains(i) ||
            lamps.containsKey(i) ||
            crystals.contains(i) ||
            levers.containsKey(i) ||
            i == gate,
    ];
  }

  factory RuneLevel.parse(String map, {int optimalMoves = 0}) {
    final rows = map.split('\n').where((r) => r.trim().isNotEmpty).toList();
    final w = rows.fold(0, (m, r) => r.length > m ? r.length : m);
    return RuneLevel._(w, rows.length, rows.map((r) => r.padRight(w)).join(), optimalMoves);
  }

  factory RuneLevel.fromData(RuneLevelData d) => RuneLevel.parse(d.map, optimalMoves: d.moves);

  final int width;
  final int height;
  final String _map;
  final int optimalMoves;

  int start = -1;
  int gate = -1;
  final Set<int> walls = {};
  final List<int> stoneStart = [];
  final List<StoneKind> stoneKinds = [];

  /// Mirror pedestals that turn when bumped; bit set in the state = `\`.
  final List<int> turners = [];
  int turnerStart = 0;

  /// Lamp cell -> beam direction.
  final Map<int, int> lamps = {};
  final List<int> crystals = [];

  /// Plate, lever and door cells -> group 0..2.
  final Map<int, int> plates = {};
  final Map<int, int> levers = {};
  final Map<int, int> doors = {};

  /// Doors that are open until their group is switched.
  final Set<int> startsOpen = {};
  late final List<bool> _solid;

  int get cells => width * height;

  bool solid(int i) => _solid[i];

  /// Cells the hero can see: everything reachable when all doors are open.
  late final Set<int> region = _flood();

  /// True when the hero can never leave the map except through the gate.
  bool get enclosed => region.every((i) {
    if (_solid[i]) return true;
    final x = i % width;
    final y = i ~/ width;
    return x > 0 && y > 0 && x < width - 1 && y < height - 1;
  });

  Set<int> _flood() {
    final seen = {start};
    final stack = [start];
    while (stack.isNotEmpty) {
      final c = stack.removeLast();
      if (_solid[c]) continue;
      for (var d = 0; d < 4; d++) {
        final n = step(c, d);
        if (n >= 0 && !walls.contains(n) && seen.add(n)) stack.add(n);
      }
    }
    return seen;
  }

  /// Neighbour in [dir] (0 up, 1 right, 2 down, 3 left) or -1 off the map.
  int step(int i, int dir) => switch (dir) {
    0 => i >= width ? i - width : -1,
    1 => i % width < width - 1 ? i + 1 : -1,
    2 => i < cells - width ? i + width : -1,
    _ => i % width > 0 ? i - 1 : -1,
  };

  RuneState get initial => RuneState(hero: start, stones: stoneStart, turned: turnerStart, levers: 0);
}

/// One position. Immutable, so undo is a list of these.
class RuneState {
  const RuneState({required this.hero, required this.stones, required this.turned, required this.levers});

  final int hero;

  /// Cell per stone, in the order of [RuneLevel.stoneKinds].
  final List<int> stones;

  /// Bit per turning mirror and per lever group.
  final int turned;
  final int levers;
}

enum RuneMove { blocked, walk, push, turn, lever, through }

class BeamPath {
  /// Cells each beam passes with entry and exit direction (-1 = stops there).
  final List<({int cell, int enter, int exit})> steps = [];
  final Set<int> lit = {};
}

/// The rules, as pure functions over [RuneState].
abstract final class RuneRules {
  static bool groupOn(RuneLevel l, RuneState s, int group) {
    var on = s.levers >> group & 1 == 1;
    for (final e in l.plates.entries) {
      if (e.value == group && (s.hero == e.key || s.stones.contains(e.key))) {
        on = !on;
        break;
      }
    }
    return on;
  }

  /// A door never closes on somebody standing in it.
  static bool doorOpen(RuneLevel l, RuneState s, int cell) =>
      s.hero == cell || s.stones.contains(cell) || groupOn(l, s, l.doors[cell]!) != l.startsOpen.contains(cell);

  static bool _free(RuneLevel l, RuneState s, int cell) =>
      cell >= 0 && !l.solid(cell) && (!l.doors.containsKey(cell) || doorOpen(l, s, cell));

  /// `/` sends up<->right and down<->left, `\` sends up<->left, down<->right.
  static int reflect(int dir, {required bool down}) => down ? 3 - dir : dir ^ 1;

  static BeamPath beams(RuneLevel l, RuneState s) {
    final path = BeamPath();
    for (final lamp in l.lamps.entries) {
      var dir = lamp.value;
      var c = l.step(lamp.key, dir);
      for (var guard = 0; c >= 0 && guard < l.cells * 4; guard++) {
        final enter = dir;
        final t = l.turners.indexOf(c);
        final k = s.stones.indexOf(c);
        if (t >= 0) {
          dir = reflect(dir, down: s.turned >> t & 1 == 1);
        } else if (k >= 0 && l.stoneKinds[k] != StoneKind.boulder) {
          dir = reflect(dir, down: l.stoneKinds[k] == StoneKind.slantDown);
        } else if (k >= 0 || l.solid(c) || (l.doors.containsKey(c) && !doorOpen(l, s, c))) {
          if (l.crystals.contains(c)) path.lit.add(c);
          path.steps.add((cell: c, enter: enter, exit: -1));
          break;
        }
        path.steps.add((cell: c, enter: enter, exit: dir));
        c = l.step(c, dir);
      }
    }
    return path;
  }

  static bool gateOpen(RuneLevel l, RuneState s) => l.crystals.isEmpty || beams(l, s).lit.length == l.crystals.length;

  /// The position after moving in [dir], and what happened.
  static (RuneState, RuneMove) move(RuneLevel l, RuneState s, int dir) {
    final to = l.step(s.hero, dir);
    if (to < 0) return (s, RuneMove.blocked);
    if (to == l.gate) {
      if (!gateOpen(l, s)) return (s, RuneMove.blocked);
      return (RuneState(hero: to, stones: s.stones, turned: s.turned, levers: s.levers), RuneMove.through);
    }
    final t = l.turners.indexOf(to);
    if (t >= 0) {
      return (RuneState(hero: s.hero, stones: s.stones, turned: s.turned ^ 1 << t, levers: s.levers), RuneMove.turn);
    }
    final lever = l.levers[to];
    if (lever != null) {
      return (
        RuneState(hero: s.hero, stones: s.stones, turned: s.turned, levers: s.levers ^ 1 << lever),
        RuneMove.lever,
      );
    }
    if (!_free(l, s, to)) return (s, RuneMove.blocked);
    final k = s.stones.indexOf(to);
    if (k < 0) {
      return (RuneState(hero: to, stones: s.stones, turned: s.turned, levers: s.levers), RuneMove.walk);
    }
    final next = l.step(to, dir);
    if (!_free(l, s, next) || s.stones.contains(next)) return (s, RuneMove.blocked);
    return (RuneState(hero: to, stones: [...s.stones]..[k] = next, turned: s.turned, levers: s.levers), RuneMove.push);
  }
}

/// Mutable play state with undo.
class RuneGateLogic {
  RuneGateLogic(this.level, {this.moveLimit}) : state = level.initial {
    beam = RuneRules.beams(level, state);
  }

  final RuneLevel level;

  /// Story missions may cap the number of moves.
  final int? moveLimit;
  RuneState state;
  late BeamPath beam;
  final List<RuneState> _history = [];

  int get moves => _history.length;
  bool get canUndo => _history.isNotEmpty && !over;
  bool get solved => state.hero == level.gate;
  bool get outOfMoves => !solved && moveLimit != null && moves >= moveLimit!;
  bool get over => solved || outOfMoves;
  bool get gateOpen => beam.lit.length == level.crystals.length;

  RuneMove step(int dir) {
    if (over) return RuneMove.blocked;
    final (next, move) = RuneRules.move(level, state, dir);
    if (move == RuneMove.blocked) return move;
    _history.add(state);
    _set(next);
    return move;
  }

  void _set(RuneState s) {
    state = s;
    beam = RuneRules.beams(level, s);
  }

  bool undo() {
    if (!canUndo) return false;
    _set(_history.removeLast());
    return true;
  }

  void restart() {
    if (over) return;
    _history.clear();
    _set(level.initial);
  }

  /// Most moves that still earn three stars.
  static int goalFor(int optimal) => optimal + (optimal ~/ 5 < 4 ? 4 : optimal ~/ 5);

  static int stars(int moves, int optimal) => starsLowerBetter(moves, goalFor(optimal), optimal * 2 + 10);

  static int score(int moves, int optimal, Duration time) =>
      (optimal * 30 + 200 - (moves - optimal) * 5 - time.inSeconds).clamp(10, 99999);

  LevelResult result(Duration time) => LevelResult(
    completed: solved,
    stars: solved ? stars(moves, level.optimalMoves) : 0,
    score: solved ? score(moves, level.optimalMoves, time) : 0,
    time: time,
    stats: {'moves': moves},
  );
}
