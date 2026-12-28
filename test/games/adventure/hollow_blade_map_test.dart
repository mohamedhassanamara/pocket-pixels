import 'dart:collection';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_extras.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_map.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_rooms.dart';

/// Tools by number: 0 boomerang, 1 bombs, 2 grapple, 3 lantern, 4 boots, 5 rod.
typedef Tools = Set<int>;

bool _walk(String g, Tools tools, {required bool solved}) => switch (g) {
  // Spikes count as walls: nobody should have to step on them.
  '.' || 'T' || '1' || '2' || '3' || '4' || '5' || '*' || '+' || 'P' || 'X' || 'Z' || 't' || 'K' || 'k' => true,
  'o' => true,
  'c' => tools.contains(1),
  'D' => solved,
  _ => false,
};

/// Tiles the hero can stand on, from [from], with [tools].
Set<(int, int)> _flood(BladeRoom r, List<(int, int)> from, Tools tools, {bool solved = true, Set<(int, int)>? blocks}) {
  final boxes = blocks ?? (solved ? const <(int, int)>{} : r.find('B').toSet());
  bool ok(int x, int y) {
    if (x < 1 || y < 1 || x >= BladeRoom.w - 1 || y >= BladeRoom.h - 1 || boxes.contains((x, y))) return false;
    final g = r.tiles[y][x];
    return g == 'B' || _walk(g, tools, solved: solved);
  }

  final seen = <(int, int)>{
    for (final f in from)
      if (ok(f.$1, f.$2)) f,
  };
  final queue = Queue<(int, int)>.of(seen);
  while (queue.isNotEmpty) {
    final (x, y) = queue.removeFirst();
    void go(int nx, int ny) {
      if (ok(nx, ny) && seen.add((nx, ny))) queue.add((nx, ny));
    }

    for (final (dx, dy) in kDirs) {
      go(x + dx, y + dy);
      // Boots leap over up to two pits or water tiles.
      if (tools.contains(4)) {
        for (var n = 2; n <= 3; n++) {
          final gap = [for (var i = 1; i < n; i++) (x + dx * i, y + dy * i)];
          if (gap.every((t) => _in(t) && '_~'.contains(r.tiles[t.$2][t.$1]))) go(x + dx * n, y + dy * n);
        }
      }
      // The grapple flies over water and pits to a post.
      if (tools.contains(2)) {
        for (var i = 1; i <= 8; i++) {
          final t = (x + dx * i, y + dy * i);
          if (!_in(t)) break;
          final g = r.tiles[t.$2][t.$1];
          if (g == 'g') {
            go(t.$1 - dx, t.$2 - dy);
            break;
          }
          if (g == '#' || g == 'x' || g == 'c') break;
        }
      }
    }
  }
  return seen;
}

bool _in((int, int) t) => t.$1 >= 0 && t.$2 >= 0 && t.$1 < BladeRoom.w && t.$2 < BladeRoom.h;

/// Whether shots reach [to] from one of the [stand] tiles in a straight line.
bool _shoot(BladeRoom r, Set<(int, int)> stand, (int, int) to, {required bool grates, int range = 6}) {
  for (final (dx, dy) in kDirs) {
    for (var i = 1; i <= range; i++) {
      final t = (to.$1 + dx * i, to.$2 + dy * i);
      if (!_in(t)) break;
      if (stand.contains(t)) return true;
      final g = r.tiles[t.$2][t.$1];
      if (g == '#' || g == 'c' || (g == 'x' && !grates)) break;
    }
  }
  return false;
}

/// Pushes blocks onto plates; true when some order of pushes works.
bool _blocks(BladeRoom r, List<(int, int)> from, Tools tools) {
  final goal = r.find('T').toSet();
  final start = r.find('B').toSet();
  String key(Set<(int, int)> b, (int, int) at) =>
      '${b.toList()..sort((p, q) => p.toString().compareTo(q.toString()))}$at';
  final seen = <String>{};
  final queue = Queue<(Set<(int, int)>, List<(int, int)>)>()..add((start, from));
  while (queue.isNotEmpty && seen.length < 60000) {
    final (boxes, at) = queue.removeFirst();
    if (goal.every(boxes.contains)) return true;
    final area = _flood(r, at, tools, solved: false, blocks: boxes);
    if (area.isEmpty) continue;
    final corner = area.reduce((p, q) => p.$2 * 100 + p.$1 < q.$2 * 100 + q.$1 ? p : q);
    if (!seen.add(key(boxes, corner))) continue;
    for (final (bx, by) in boxes) {
      for (final (dx, dy) in kDirs) {
        final to = (bx + dx, by + dy);
        if (!area.contains((bx - dx, by - dy)) || boxes.contains(to) || !_in(to)) continue;
        if (!'.T'.contains(r.tiles[to.$2][to.$1]) || to.$1 < 1 || to.$2 < 1 || to.$1 > 13 || to.$2 > 11) continue;
        queue.add((
          {...boxes}
            ..remove((bx, by))
            ..add(to),
          [(bx, by)],
        ));
      }
    }
  }
  return false;
}

/// Three tiles in front of a door.
List<(int, int)> _entry(int dir) {
  final (x, y) = BladeRoom.gate(dir);
  final (dx, dy) = kDirs[dir];
  return [(x - dx, y - dy)];
}

class _Walk {
  _Walk(this.map, this.tools, this.world);

  final BladeMap map;
  final Tools tools;
  final int world;
  final Set<(int, int)> none = {};
  final Map<BladeRoom, Set<(int, int)>> reach = {};
  final Set<BladeRoom> solved = {};
  int keys = 0;
  int locksOpened = 0;
  final Set<BladeRoom> keyRooms = {};

  bool _solvable(BladeRoom r, List<(int, int)> from) {
    final area = _flood(r, from, tools, solved: false);
    for (final s in r.find('s')) {
      final near = kDirs.any((d) => area.contains((s.$1 + d.$1, s.$2 + d.$2)));
      if (!near && !(tools.contains(0) && _shoot(r, area, s, grates: false))) return false;
    }
    for (final m in r.find('m')) {
      if (!tools.contains(5) || !_shoot(r, area, m, grates: true)) return false;
    }
    for (final h in r.find('h')) {
      if (!tools.contains(3) || !kDirs.any((d) => area.contains((h.$1 + d.$1, h.$2 + d.$2)))) return false;
    }
    return !r.has('T') || _blocks(r, from, tools);
  }

  /// Repeats until nothing new opens. Locked doors are opened one by one in
  /// the worst order the player could choose only when keys suffice for all.
  void run({Door? hold}) {
    reach[map.start] = _flood(map.start, [(7, 6)], tools);
    var changed = true;
    while (changed) {
      changed = false;
      for (final r in reach.keys.toList()) {
        final entries = [
          if (identical(r, map.start)) (7, 6),
          for (var d = 0; d < 4; d++)
            if (r.doors[d] != null && r.doors[d]!.isOpen && reach.containsKey(r.doors[d]!.other(r))) ..._entry(d),
        ];
        // The hero comes in through one door at a time.
        final from = [...entries, ...reach[r]!];
        // Tools lie in reach before they are needed.
        final area = _flood(r, from, tools, solved: solved.contains(r));
        if (area.length > reach[r]!.length) {
          reach[r] = area;
          changed = true;
        }
        for (final (x, y) in r.find('t')) {
          if (area.contains((x, y)) && tools.add(world)) changed = true;
        }
        if (!solved.contains(r) && entries.any((e) => _solvable(r, [e]))) {
          solved.add(r);
          changed = true;
        }
        final hasKey = r.find('K').any(area.contains) || (solved.contains(r) && r.find('k').any((k) => _near(area, k)));
        if (hasKey && keyRooms.add(r)) {
          keys++;
          changed = true;
        }
        for (var d = 0; d < 4; d++) {
          final door = r.doors[d];
          if (door == null || !_entry(d).any(area.contains)) continue;
          if (!door.isOpen && !identical(door, hold)) {
            final opens = switch (door.kind) {
              DoorKind.open => true,
              DoorKind.cracked => tools.contains(1),
              DoorKind.shut => solved.contains(door.guard),
              DoorKind.locked => keys > locksOpened,
            };
            if (!opens) continue;
            if (door.kind == DoorKind.locked) locksOpened++;
            door.isOpen = true;
            changed = true;
          }
          if (!door.isOpen) continue;
          final to = door.other(r);
          final inside = _flood(to, _entry((d + 2) % 4), tools, solved: solved.contains(to));
          final old = reach[to] ?? {};
          if (!old.containsAll(inside) || !reach.containsKey(to)) {
            reach[to] = {...old, ...inside};
            changed = true;
          }
        }
      }
    }
  }

  static bool _near(Set<(int, int)> a, (int, int) t) =>
      a.contains(t) || kDirs.any((d) => a.contains((t.$1 + d.$1, t.$2 + d.$2)));
}

void main() {
  test('rooms are 13 by 11 and use known glyphs', () {
    final glyphs = RegExp(r'^[.#x~_^ocBTsmhDgKk*+PXZt12345]*$');
    BladeRooms.all.forEach((name, rows) {
      expect(rows.length, BladeRooms.height, reason: name);
      for (final r in rows) {
        expect(r.length, lessThanOrEqualTo(BladeRooms.width), reason: '$name: $r');
        expect(glyphs.hasMatch(r), isTrue, reason: '$name: $r');
      }
    });
    final used = BladeStages.all.expand((s) => s.join().split('')).toSet();
    for (final name in BladeRooms.all.keys) {
      expect(used, contains(name), reason: 'room $name is never used');
    }
  });

  for (final (i, layout) in BladeStages.all.indexed) {
    _wing(i, layout);
    _wing(i, layout, spikes: masterSpikes(i ~/ 5));
  }
}

void _wing(int i, List<String> layout, {int spikes = 0}) {
  BladeMap wing() => BladeMap(layout, spikes: spikes, seed: i);
  final world = i ~/ 5;
  final boss = i % 5 == 4;
  test('${spikes > 0 ? 'Master ' : ''}stage ${world + 1}-${i % 5 + 1} can be finished and holds its shards', () {
    final map = wing();
    expect(map.rooms.any((r) => r.spikes.isNotEmpty), spikes > 0);
    expect(map.fromStart.length, map.rooms.length, reason: 'every room is joined');
    expect(map.rooms.length, boss ? 5 : inInclusiveRange(9, 15));
    expect(map.shards.length, boss ? 1 : 3);
    expect(map.rooms.where((r) => r.letter == 'P').length, 1);
    final own = {for (var t = 0; t < world; t++) t, if (i % 5 > 0) world};
    final walk = _Walk(map, {...own}, world)..run();
    final goal = map.rooms.firstWhere((r) => r.letter == (boss ? 'Z' : 'X'));
    expect(
      walk.reach[goal]?.contains((7, 6)) ?? false,
      isTrue,
      reason: 'no way out; reached ${[for (final r in walk.reach.keys) r.letter]}',
    );
    expect(walk.tools, contains(world));
    final locks = map.doors.where((d) => d.kind == DoorKind.locked).length;
    expect(walk.keys, locks, reason: 'as many keys as locks');
    // No lock may hide a key another lock needs: each must be able to wait.
    for (var n = 0; n < locks; n++) {
      final m = wing();
      final held = m.doors.where((d) => d.kind == DoorKind.locked).elementAt(n);
      final w = _Walk(m, {...own}, world)..run(hold: held);
      expect(w.keys - w.locksOpened, greaterThanOrEqualTo(1), reason: 'lock $n can run out of keys');
    }

    final later = _Walk(wing(), {0, 1, 2, 3, 4, 5}, world)..run();
    for (final (r, x, y) in later.map.shards) {
      final area = later.reach[r] ?? {};
      final near = area.contains((x, y)) || _shoot(r, area, (x, y), grates: false);
      expect(near, isTrue, reason: 'shard in room ${r.letter}');
    }
  });
}
