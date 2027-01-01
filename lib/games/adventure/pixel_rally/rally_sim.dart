import 'dart:math' as math;

import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_car.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_champion.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_driver.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_extras.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_track.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_tracks.dart';
import 'package:pocket_pixels/games/adventure/shared/ghost.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

const int kLaps = 3;

/// Steps between two saved places of a ghost.
const int kGhostStep = 6;

/// How much faster the rivals get from cup to cup.
const List<double> kCupPace = [0.93, 0.94, 0.95, 0.96, 0.965, 0.97];

class RallySim extends StageSim {
  RallySim(super.run) {
    trial = stage.mode?.id == 'trial';
    mirror = stage.mode?.id == 'mirror';
    world = stage.isPost ? stage.variant % 6 : stage.world;
    index = trial ? world * 5 + 1 : (mirror ? world * 5 + 4 : stage.index);
    final (plan, things) = kRallyTracks[index];
    track = RallyTrack(plan, things, mirror: mirror);
    if (run.master && !stage.isPost) RallyExtras.harden(track, stage.index);
    player = Car(track, 0);
    cars.add(player);
    final fights = stage.isBoss || mirror;
    if (!trial) {
      for (var i = 1; i <= (run.options['rivals'] ?? 5); i++) {
        cars.add(Car(track, fights && i == (run.options['rivals'] ?? 5) ? 6 : i));
      }
    }
    for (final (i, c) in cars.indexed) {
      // The player starts last and passes everybody.
      final slot = i == 0 ? cars.length - 1 : cars.length - 1 - i;
      c
        ..line(4 + slot * 3, slot.isEven ? -14 : 14)
        ..grip = _dryGrip;
      if (!stage.isPost) c.travel += _from * track.length;
      drivers.add(Driver(this, c, _temperOf(c)));
    }
    if (fights && !trial) champion = Champion(this, cars.last, world);
    if (trial) {
      ghost = (run.data['ghost$world'] as List<dynamic>?)?.cast<num>();
      _bestLap = (run.data['lap$world'] as num?)?.toInt();
    }
    _lap = math.max(0, player.lap);
    if (run.options['item'] case final num i) player.item = RallyItem.values[i.toInt()];
    player.meter = (run.options['meter'] ?? 0).toDouble();
  }

  /// The lap to start in: 1 is the second, 2 the last one.
  int get _from => run.from > 0 && run.from < kLaps ? run.from : 0;
  Temper _temperOf(Car c) => (run.master ? kMasterTempers : kTempers)[c.driver];
  double get _dryGrip => (run.options['grip'] ?? (world == 3 ? 0.8 : 1)).toDouble();

  late final bool trial;
  late final bool mirror;

  /// The cup, and the track in the list.
  late final int world;
  late final int index;
  late final RallyTrack track;
  late final Car player;
  final List<Car> cars = [];
  final List<Driver> drivers = [];
  Champion? champion;
  final List<Hazard> hazards = [];
  final List<Shell> shells = [];
  late final SeededRng rng = SeededRng(stage.index * 97 + 5);

  /// Lights before the start.
  int countdown = 200;

  /// Best lap so far as x and y every [kGhostStep] steps, and its length.
  List<num>? ghost;
  int? _bestLap;
  int? get bestLap => _bestLap;
  int lapStart = 0;
  final List<int> _trace = [];
  int _lap = 0;
  bool _full = false;
  int _bumps = 0;

  // What the rules of a room can count.
  int _boosts = 0;
  int _pads = 0;
  int _grass = 0;
  int _drifts = 0;
  int _sliding = 0;
  int _items = 0;
  int _knocks = 0;
  bool _wasOff = false;

  /// What hit the player, for tests.
  final List<String> log = [];

  /// A word across the screen, and how long it stays.
  String banner = '';
  int bannerSteps = 0;
  void tell(String text) {
    banner = text;
    bannerSteps = 80;
  }

  /// Test hook: the player drives itself.
  bool autopilot = false;

  bool get running => countdown <= 0;
  @override
  int get hearts => 0;
  @override
  int get maxHearts => 0;
  @override
  double get progress => (player.travel / (track.length * kLaps)).clamp(0, 1);

  /// A time trial counts its best lap.
  @override
  double get time => trial && won && _bestLap != null ? _bestLap! * kStep : super.time;

  /// `passed` is how many cars are behind the player.
  @override
  Map<String, int> get counts => {
    'boosts': _boosts,
    'pads': _pads,
    'grass': _grass,
    'drifts': _drifts,
    'items': _items,
    'bumps': _knocks,
    'passed': cars.length - placeOf(player),
  };

  /// The pose is the direction of the nose in degrees, spins included.
  @override
  GhostPose? get ghostPose => stage.isPost
      ? null
      : (x: player.x, y: player.y, pose: (player.heading * 180 / math.pi + player.spin * 22.5).round() % 360);

  @override
  (String, double)? get boss => champion == null
      ? null
      : (champion!.plan.name, 1 - (champion!.car.travel / (track.length * kLaps)).clamp(0.0, 1.0));

  int placeOf(Car c) {
    int rank(Car o) => o.finished == null ? o.travel : 1000000 - o.finished!;
    return 1 + cars.where((o) => o != c && rank(o) > rank(c)).length;
  }

  /// Rivals wait a little for the player, and hurry a little behind.
  double paceOf(Car c) {
    if (c.driver == 0) return 1;
    final base = _temperOf(c).pace * kCupPace[world];
    final behind = (player.travel - c.travel) / 60;
    return base * (1 + (behind * 0.03).clamp(-0.05, 0.025));
  }

  @override
  void step(StagePad pad) {
    if (countdown > 0) {
      countdown--;
      if (countdown == 0) {
        cue(Sfx.levelUp, haptic: Haptic.medium);
        lapStart = frame;
      } else if (countdown % 60 == 0) {
        cue(Sfx.tick);
      }
      return;
    }
    if (bannerSteps > 0) bannerSteps--;
    champion?.step();
    for (final (i, c) in cars.indexed) {
      final drive = i == 0 && !autopilot
          ? Drive(steer: _steer(pad), drift: pad.a, turbo: pad.bDown, item: pad.cDown)
          : drivers[i].next();
      final boosted = c.boost;
      final full = c.meter;
      c.step(c.finished == null ? drive : Drive(steer: drive.steer), pace: c.finished == null ? paceOf(c) : 0.6);
      if (drive.item && c.item != null && c.finished == null) _use(c);
      if (i == 0) _count(c, full);
      if (i == 0 && c.boost > boosted) puff(c.x, c.y, 6, sfx: Sfx.whoosh);
      _road(c);
    }
    _shove();
    _roll();
    _laps();
  }

  /// A person picks the side of the road and the car keeps to it: with the
  /// thumb off the wheel it loosely follows the middle, at full lock it cuts
  /// right to the edge. Tuned so that steering late still beats not steering.
  double _steer(StagePad pad) {
    if (!pad.thumbs || autopilot) return pad.x;
    final c = player;
    final (tx, ty) = track.point(c.at + 5 + c.speed ~/ 17).beside(pad.x * (kRoad - 6));
    final off = wrapAngle(math.atan2(ty - c.y, tx - c.x) - c.way);
    final hold = (off - (c.drifting ? c.slip * 0.35 : 0)) * 1.1;
    return (hold + pad.x * 0.25).clamp(-1.0, 1.0);
  }

  void _count(Car c, double full) {
    if (full >= 0.3 && c.meter == 0) _boosts++;
    if (c.onGrass && !_wasOff) _grass++;
    _wasOff = c.onGrass;
    // A short tap is not a drift yet.
    _sliding = c.drifting ? _sliding + 1 : 0;
    if (_sliding == 12) _drifts++;
  }

  void _road(Car c) {
    c.grip = _dryGrip;
    for (final (n, i) in track.items.indexed) {
      if (i.gone > 0) {
        if (c.driver == 0) i.gone--;
        continue;
      }
      final d = (i.at - c.at).abs();
      if (d > 4 && d < track.length - 4) continue;
      final near = (i.x - c.x) * (i.x - c.x) + (i.y - c.y) * (i.y - c.y);
      switch (i.thing) {
        case RoadThing.boost:
          if (near > 196) continue;
          if (c == player && c.boost < 40) _pads++;
          c.push(46);
        case RoadThing.box:
          if (near > 170) continue;
          i.gone = 240;
          c.item ??= RallyItem.values[rng.nextInt(3)];
          if (c == player) puff(i.x, i.y, 7, sfx: Sfx.pop);
        case RoadThing.puddle:
          if (near < 144) c.speed *= 0.965;
        case RoadThing.cone:
          if (near > 100) continue;
          i.gone = 600;
          c.speed *= 0.5;
          if (c != player) continue;
          puff(i.x, i.y, 6);
          _hit('cone');
        case RoadThing.postcard:
          if (c != player || near > 170) continue;
          final k = track.items.take(n).where((o) => o.thing == RoadThing.postcard).length;
          if (stage.isPost || secrets >> k & 1 == 1) continue;
          secrets |= 1 << k;
          score += 150;
          puff(i.x, i.y, 13, count: 18, sfx: Sfx.star);
          tell('POSTCARD!');
      }
    }
    var wet = false;
    for (final h in hazards) {
      if (!h.armed || h.gone || (h.owner == c && h.age < 200)) continue;
      final near = math.sqrt((h.x - c.x) * (h.x - c.x) + (h.y - c.y) * (h.y - c.y));
      if (h.kind == HazardKind.bolt && h.struck == 0 && c == player && near < 60) {
        h.struck = 1;
        cue(Sfx.tick);
      }
      if (near > h.wide + 4) continue;
      switch (h.kind) {
        case HazardKind.oil:
          h.gone = true;
          _spin(c, 'oil');
        case HazardKind.cone:
          h.gone = true;
          c.speed *= 0.45;
          puff(h.x, h.y, 6);
          if (c == player) _hit('cone');
        case HazardKind.smoke:
          c.speed *= 0.97;
        case HazardKind.ice:
          c.grip = 0.22;
        case HazardKind.bolt:
          if (h.struck > 10 && h.struck < 30) _spin(c, 'bolt');
        case HazardKind.turnip:
          _knock(c, h, 'turnip', 0.45);
        case HazardKind.water:
          if (wet) continue;
          wet = true;
          final p = track.points[c.at];
          c
            ..speed *= 0.992
            ..x -= math.sin(p.angle) * h.roll * 0.55
            ..y += math.cos(p.angle) * h.roll * 0.55
            ..place();
        case HazardKind.pickle:
          c
            ..item = null
            ..meter = 0;
          _knock(c, h, 'pickle', 0.7);
          if (c == player) tell('PICKLE!');
        case HazardKind.snowball:
          h.gone = true;
          _spin(c, 'snowball');
        case HazardKind.lamp:
          if (h.lit) _spin(c, 'lamp');
        case HazardKind.flame:
          c.boost = 0;
          _knock(c, h, 'flame', 0.6);
      }
    }
  }

  /// Something gives way, and the car keeps only a share of its speed.
  void _knock(Car c, Hazard h, String by, double keeps) {
    h.gone = true;
    c.speed *= keeps;
    puff(h.x, h.y, 6);
    if (c == player) _hit(by);
  }

  void _hit(String by) {
    log.add(by);
    hits++;
    cue(Sfx.bump, haptic: Haptic.medium, shake: 2, freeze: 2);
  }

  void _spin(Car c, String by) {
    if (!c.startSpin()) return;
    puff(c.x, c.y, 4);
    if (c == player) _hit(by);
  }

  void _use(Car c) {
    if (c == player) _items++;
    switch (c.item!) {
      case RallyItem.oil:
        hazards.add(Hazard(HazardKind.oil, track, (c.at - 3) % track.length, c.side.clamp(-kRoad, kRoad), owner: c));
        if (c == player) cue(Sfx.pop);
      case RallyItem.shell:
        shells.add(Shell(c, at: c.at + 2, side: c.side.clamp(-kRoad, kRoad), swing: c.side > 0 ? -14 : 14));
        if (c == player) cue(Sfx.whoosh);
      case RallyItem.fizz:
        c.push(75);
        if (c == player) cue(Sfx.levelUp);
    }
    c.item = null;
  }

  void _roll() {
    for (final h in hazards) {
      h
        ..age += 1
        ..move(near: (h.at - player.at) % track.length < 14);
      if (h.struck > 0) h.struck++;
      if (h.age > h.life || h.struck > 40) h.gone = true;
    }
    hazards.removeWhere((h) => h.gone);
    for (final s in shells) {
      s.step(track);
      final (x, y) = s.where(track);
      for (final c in cars) {
        if (s.gone || (c == s.owner && s.age < 90)) continue;
        if ((c.x - x).abs() > 7.5 || (c.y - y).abs() > 7.5) continue;
        s.gone = true;
        _spin(c, 'shell');
      }
    }
    shells.removeWhere((s) => s.gone);
  }

  /// Cars push each other apart.
  void _shove() {
    for (var i = 0; i < cars.length; i++) {
      for (var j = i + 1; j < cars.length; j++) {
        final a = cars[i];
        final b = cars[j];
        final dx = b.x - a.x;
        final dy = b.y - a.y;
        final d = math.sqrt(dx * dx + dy * dy);
        if (d >= 13 || d < 0.01) continue;
        final push = (13 - d) / 2;
        a
          ..x -= dx / d * push
          ..y -= dy / d * push
          ..place();
        b
          ..x += dx / d * push
          ..y += dy / d * push
          ..place();
        if (i == 0 && frame - _bumps > 20) {
          _bumps = frame;
          _knocks++;
          cue(Sfx.bump, haptic: Haptic.light);
        }
      }
    }
  }

  void _laps() {
    final goal = track.length * kLaps;
    for (final c in cars) {
      if (c.finished == null && c.travel >= goal) c.finished = frame;
    }
    if (trial && (frame - lapStart) % kGhostStep == 0) {
      _trace
        ..add(player.x.round())
        ..add(player.y.round());
    }
    if (player.lap > _lap) {
      _lap = player.lap;
      if (trial) _keepLap();
      lapStart = frame;
      if (_lap < kLaps) {
        puff(player.x, player.y, 7, count: 14, sfx: Sfx.chime4);
        if (!trial) tell(_lap == kLaps - 1 ? 'LAST LAP!' : 'LAP ${_lap + 1}');
      }
    }
    if (player.finished == null || _full) return;
    _full = true;
    final place = placeOf(player);
    final beaten = champion == null ? place <= 3 : player.finished! <= (champion!.car.finished ?? frame + 1);
    score += trial ? 100 : (7 - place) * 100;
    if (trial || beaten) {
      won = true;
      puff(player.x, player.y, 8, count: 30, sfx: Sfx.success);
    } else {
      failed = true;
      cue(Sfx.fail);
    }
  }

  void _keepLap() {
    final steps = frame - lapStart;
    if (_bestLap == null || steps < _bestLap!) {
      _bestLap = steps;
      ghost = List.of(_trace);
      run.data['ghost$world'] = ghost;
      run.data['lap$world'] = steps;
      tell('BEST LAP!');
    }
    _trace.clear();
  }

  /// Where the ghost of the best lap is now.
  (double, double)? get ghostAt {
    final g = ghost;
    if (g == null || !running) return null;
    final f = (frame - lapStart) / kGhostStep;
    final i = f.floor() * 2;
    if (i + 3 >= g.length) return null;
    final t = f - f.floor();
    return (g[i] + (g[i + 2] - g[i]) * t, g[i + 1] + (g[i + 3] - g[i + 1]) * t);
  }
}
