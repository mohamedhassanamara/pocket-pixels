import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/pixel_derby/pixel_derby_logic.dart';

/// Horse positions during a race whose finishing order is already drawn.
///
/// Each horse runs at the field's pace plus its own slow surges. The surges
/// fade out by [settled] of the track; what is left is the gap each horse
/// finishes with, so nobody swaps places on the final stretch.
class DerbyMotion {
  /// [look] only shapes surges and gaps, never who finishes where.
  DerbyMotion(List<int> order, SeededRng look) : order = List.unmodifiable(order) {
    var gap = 0.0;
    for (var place = 0; place < order.length; place++) {
      if (place > 0) gap += 5 + look.nextDouble() * 8;
      _gap[order[place]] = gap;
    }
    for (var h = 0; h < derbyHorses; h++) {
      _a1[h] = 12 + look.nextDouble() * 12;
      _f1[h] = 0.8 + look.nextDouble() * 0.8;
      _p1[h] = look.nextDouble() * 2 * math.pi;
      _a2[h] = 3 + look.nextDouble() * 4;
      _f2[h] = 2 + look.nextDouble() * 1.5;
      _p2[h] = look.nextDouble() * 2 * math.pi;
    }
  }

  static const track = 1300.0;
  static const pace = 72.0;
  static const _launch = 1.5;
  static const settled = 0.85;

  final List<int> order;
  final Float64List _gap = Float64List(derbyHorses);
  final Float64List _a1 = Float64List(derbyHorses);
  final Float64List _f1 = Float64List(derbyHorses);
  final Float64List _p1 = Float64List(derbyHorses);
  final Float64List _a2 = Float64List(derbyHorses);
  final Float64List _f2 = Float64List(derbyHorses);
  final Float64List _p2 = Float64List(derbyHorses);

  /// Nose position of each horse on the track.
  final Float64List x = Float64List(derbyHorses);

  /// Horses from first to last right now. Refreshed by [rank].
  final Int32List standing = Int32List.fromList([0, 1, 2, 3, 4, 5]);

  double time = 0;

  /// Distance covered by the pace line that the camera follows.
  double paceX = 0;

  double get share => paceX / track;
  bool get leaderHome => paceX >= track;
  bool get allHome => x[order[order.length - 1]] >= track;

  void advance(double dt) {
    time += dt;
    paceX = time < _launch ? pace * time * time / (2 * _launch) : pace * (time - _launch / 2);
    final u = share;
    final e = u >= settled ? 0.0 : math.sin(math.pi * u / settled);
    for (var h = 0; h < derbyHorses; h++) {
      var p = paceX - _gap[h] * u;
      if (e > 0) {
        p +=
            e *
            e *
            (_a1[h] * math.sin(2 * math.pi * _f1[h] * u + _p1[h]) +
                _a2[h] * math.sin(2 * math.pi * _f2[h] * u + _p2[h]));
      }
      x[h] = p;
    }
  }

  /// Sorts [standing] by position without allocating.
  void rank() {
    for (var i = 1; i < derbyHorses; i++) {
      final h = standing[i];
      var j = i - 1;
      while (j >= 0 && x[standing[j]] < x[h]) {
        standing[j + 1] = standing[j];
        j--;
      }
      standing[j + 1] = h;
    }
  }
}

/// The commentary ticker. Every line states what is on the track right now.
abstract final class DerbyTalk {
  /// Share of the track at which each line is read; the last one is spoken
  /// when the winner is home.
  static const List<double> marks = [0, 0.2, 0.4, 0.62, DerbyMotion.settled, 1];

  static String line(int mark, List<String> names, List<int> standing) {
    String n(int place) => names[standing[place]];
    return switch (mark) {
      0 => 'And they are off!',
      1 => '${n(0)} sets the pace.',
      2 => '${n(0)} leads, then ${n(1)}.',
      3 => '${n(0)} ahead. ${n(5)} at the back.',
      4 => 'Last stretch: ${n(0)} in front.',
      _ => '${n(0)} wins!',
    };
  }
}
