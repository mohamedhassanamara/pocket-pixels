import 'dart:math' as math;

import 'package:pocket_pixels/games/adventure/shadow_step/shadow_guard.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_rooms.dart';

const double kFloorTile = 12;
const int kRoomWide = 15;

/// Steps a light barrier is on, and off.
const int kBarrierOn = 84;
const int kBarrierOff = 96;

/// All rooms of a route, stacked upwards into one map.
class ShadowMap {
  ShadowMap(String route) {
    final rows = <String>[];
    // The first room of the route is at the bottom.
    for (final c in route.split('').reversed) {
      final room = ShadowRooms.all[c]!;
      final top = rows.length;
      rows.addAll(room.rows);
      room.patrols.forEach((glyph, round) {
        for (final (y, r) in room.rows.indexed) {
          final x = r.indexOf(glyph);
          if (x >= 0) guards.add(Guard(GuardKind.of(glyph), x, top + y, round));
        }
      });
    }
    rows.addAll(const ['#.............#', '#..b.......b..#', '#.............#', '###############']);
    for (final (y, r) in rows.indexed) {
      final line = r.split('');
      for (var x = 0; x < line.length; x++) {
        switch (line[x]) {
          case 'S':
            secrets.add((x, y));
          case 'T':
            treasure = (x, y);
          case 'F':
            flags.add((x, y));
          case 'x':
            loot.add((x, y));
          case 'B':
            boss = (x, y);
          case 'D':
            locks.add((x, y));
          case 'G' || 'H' || 'N' || 'K' || 'J' || '.':
            break;
          case _:
            continue;
        }
        if (line[x] != 'D') line[x] = line[x] == 'K' || line[x] == 'J' ? 'k' : '.';
      }
      cells.add(line);
    }
    // Secrets count from the start of the stage on.
    secrets.sort((a, b) => b.$2 - a.$2);
  }

  final List<List<String>> cells = [];
  final List<Guard> guards = [];
  final List<(int, int)> secrets = [];
  final List<(int, int)> flags = [];
  final List<(int, int)> loot = [];
  final List<(int, int)> locks = [];
  (int, int)? treasure;
  (int, int)? boss;

  int get height => cells.length;

  /// Where the hero starts.
  (int, int) get start => (7, height - 3);

  String at(int x, int y) => x < 0 || y < 0 || x >= kRoomWide || y >= height ? '#' : cells[y][x];

  /// Nobody walks through these.
  bool solid(int x, int y) => switch (at(x, y)) {
    '#' || 'c' || 'D' || 'k' || 'E' => true,
    _ => false,
  };

  /// Nobody sees through these.
  bool opaque(int x, int y) => switch (at(x, y)) {
    '#' || 'c' || 'D' || 'E' => true,
    _ => false,
  };

  static bool barrierOn(int frame) => frame % (kBarrierOn + kBarrierOff) < kBarrierOn;

  /// Whether the line between two places is free.
  bool clear(double x0, double y0, double x1, double y1) {
    final dx = x1 - x0;
    final dy = y1 - y0;
    final n = (math.max(dx.abs(), dy.abs()) / 3).ceil();
    for (var i = 1; i < n; i++) {
      final x = x0 + dx * i / n;
      final y = y0 + dy * i / n;
      if (opaque((x / kFloorTile).floor(), (y / kFloorTile).floor())) return false;
    }
    return true;
  }

  /// First step of the shortest way between two tiles, or null.
  (int, int)? towards((int, int) from, (int, int) to) {
    if (from == to) return null;
    // Searches backwards, so the first tile beside [from] is the answer.
    final seen = <(int, int)>{to};
    var edge = [to];
    for (var n = 0; n < 60 && edge.isNotEmpty; n++) {
      final next = <(int, int)>[];
      for (final (x, y) in edge) {
        for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
          final p = (x + dx, y + dy);
          if (p == from) return (x, y);
          if (solid(p.$1, p.$2) || !seen.add(p)) continue;
          next.add(p);
        }
      }
      edge = next;
    }
    return null;
  }
}
