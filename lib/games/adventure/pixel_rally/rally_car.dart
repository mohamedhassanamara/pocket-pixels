import 'dart:math' as math;

import 'package:pocket_pixels/games/adventure/pixel_rally/rally_track.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

/// What a driver does in one step.
class Drive {
  const Drive({this.steer = 0, this.drift = false, this.turbo = false, this.item = false});

  /// -1 left to 1 right.
  final double steer;
  final bool drift;
  final bool turbo;
  final bool item;
}

/// Things from the boxes. None of them hurts anybody.
enum RallyItem { oil, shell, fizz }

/// A car. The player and all rivals drive by the same rules.
class Car {
  Car(this.track, this.driver);

  final RallyTrack track;

  /// 0 is the player, 1 to 5 the rivals, 6 a champion.
  final int driver;
  double x = 0;
  double y = 0;

  /// Where the nose points, and where the car really goes.
  double heading = 0;
  double way = 0;
  double speed = 0;
  double _turn = 0;

  /// Nearest point of the middle line, and points driven since the start.
  int at = 0;
  int travel = 0;
  double side = 0;

  /// Filled by drifting, 0 to 1.
  double meter = 0;
  int boost = 0;
  int spin = 0;

  /// Steps in which nothing can make it spin again.
  int safe = 0;
  RallyItem? item;
  bool drifting = false;
  bool touchedWall = false;

  /// Step in which it crossed the line for the last time.
  int? finished;

  /// How well it holds the road: 1 is dry.
  double grip = 1;

  static const double top = 120;
  bool get onGrass => side.abs() > kRoad;
  double get slip => wrapAngle(heading - way);
  int get lap => travel < 0 ? 0 : travel ~/ track.length;

  /// Puts the car [back] points behind the line.
  void line(int back, double offset) {
    at = (track.length - back) % track.length;
    travel = -back;
    final p = track.points[at];
    final (px, py) = p.beside(offset);
    x = px;
    y = py;
    heading = way = p.angle;
    side = offset;
  }

  void push(int steps) => boost = math.max(boost, steps);

  bool startSpin() {
    if (spin > 0 || safe > 0) return false;
    spin = 48;
    safe = 130;
    boost = 0;
    return true;
  }

  /// [pace] scales the top speed.
  void step(Drive d, {double pace = 1}) {
    if (safe > 0) safe--;
    if (boost > 0) boost--;
    drifting = d.drift && spin == 0 && speed > 50;
    if (d.turbo && meter >= 0.3 && spin == 0) {
      push((meter * 100).round());
      meter = 0;
    }
    final steer = spin > 0 ? 0.0 : d.steer.clamp(-1.0, 1.0);
    _turn += (steer - _turn) * 0.22;
    var goal = top * pace * (1 - 0.1 * _turn.abs());
    if (drifting) goal *= 0.97;
    if (boost > 0) goal *= 1.32;
    if (onGrass && boost == 0) goal *= 0.55;
    if (spin > 0) goal *= 0.3;
    speed += (goal - speed) * (goal > speed ? (boost > 0 ? 0.09 : 0.02) : 0.045);
    heading += _turn * (drifting ? 3.7 : 2.75) * (0.35 + 0.65 * math.min(1, speed / top)) * kStep;
    if (spin > 0) spin--;
    final hold = (drifting ? 5.2 : 9.5) * grip;
    way += slip * (1 - math.exp(-hold * kStep));
    if (drifting && !onGrass && slip.abs() > 0.08) meter = math.min(1, meter + slip.abs() * 1.7 * kStep);
    x += math.cos(way) * speed * kStep;
    y += math.sin(way) * speed * kStep;
    place();
  }

  /// Finds its place on the track and keeps it inside the fence.
  void place() {
    final now = track.nearest(x, y, at);
    var moved = now - at;
    if (moved > track.length ~/ 2) moved -= track.length;
    if (moved < -track.length ~/ 2) moved += track.length;
    travel += moved;
    at = now;
    side = track.sideOf(x, y, at);
    final edge = side.abs() - kRoad - kVerge + 7;
    touchedWall = edge > 0;
    if (!touchedWall) return;
    final p = track.points[at];
    final back = edge * side.sign;
    x += math.sin(p.angle) * back;
    y -= math.cos(p.angle) * back;
    side -= back;
    // Slides along the fence, turned a little back to the road.
    speed *= 0.985;
    final along = wrapAngle(p.angle - way);
    way += along * 0.2;
    heading += wrapAngle(p.angle - heading) * 0.05;
  }
}
