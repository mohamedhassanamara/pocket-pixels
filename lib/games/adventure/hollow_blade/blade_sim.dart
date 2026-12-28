import 'dart:math' as math;

import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_boss.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_extras.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_map.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_rooms.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';
import 'package:pocket_pixels/games/adventure/shared/tile_world.dart';

const double kBladeTile = 12;

enum Tool { boomerang, bombs, grapple, lantern, boots, rod }

enum BeastKind {
  /// Strolls about.
  wander,

  /// Comes straight at the hero.
  chase,

  /// Stands and spits.
  spit,

  /// Rushes along a line it shares with the hero.
  rush,

  /// Carries a shield in front: hit it from the side or behind, or stun it.
  guard,

  /// Leaps in arcs; cannot be hit in the air.
  hop,

  /// Fades out, turns up elsewhere and casts.
  mage,

  /// Falls apart into two small ones.
  split,
}

const List<List<BeastKind>> kBeasts = [
  [BeastKind.wander, BeastKind.chase, BeastKind.hop, BeastKind.spit],
  [BeastKind.wander, BeastKind.rush, BeastKind.guard, BeastKind.spit],
  [BeastKind.split, BeastKind.hop, BeastKind.chase, BeastKind.spit],
  [BeastKind.wander, BeastKind.mage, BeastKind.guard, BeastKind.spit],
  [BeastKind.rush, BeastKind.hop, BeastKind.chase, BeastKind.mage],
  [BeastKind.guard, BeastKind.mage, BeastKind.split, BeastKind.rush],
];

class Beast {
  Beast(this.type, this.kind, this.body, this.hp, {this.captain = false, this.small = false, this.upgrade});

  /// 0-3, picks the picture.
  final int type;
  final BeastKind kind;
  final Body body;
  int hp;
  final bool captain;
  final bool small;

  /// Set in the Master Quest.
  final BeastUpgrade? upgrade;
  int dir = 2;
  int timer = 0;

  /// 0 normal, 1 warning, 2 acting.
  int mode = 0;
  int stun = 0;
  int flash = 0;
  double kx = 0;
  double ky = 0;

  /// Height above the ground while leaping.
  double lift = 0;
  bool get hidden => kind == BeastKind.mage && mode == 3;
}

class Bolt {
  Bolt(this.x, this.y, this.vx, this.vy, {this.life = 200, this.size = 6, this.magic = false, this.friendly = false});

  double x;
  double y;
  double vx;
  double vy;
  int life;
  final double size;

  /// Rod bolts hit orbs.
  final bool magic;
  final bool friendly;
}

class Bomb {
  Bomb(this.x, this.y);

  final double x;
  final double y;
  int fuse = 64;
}

class Boomerang {
  Boomerang(this.x, this.y, this.dx, this.dy);

  double x;
  double y;
  final double dx;
  final double dy;
  int steps = 0;
  bool back = false;
  static const double reach = 6 * kBladeTile;
}

/// A block on its way to the next tile.
class Push {
  Push(this.x, this.y, this.dir);

  final int x;
  final int y;
  final int dir;
  int steps = 0;
}

class BladeSim extends StageSim {
  BladeSim(super.run)
    : map = BladeMap(
        layoutFor(run.stage),
        spikes: run.master ? masterSpikes(run.stage.world) : 0,
        seed: run.stage.index,
      ) {
    world = stage.isPost ? 0 : stage.world;
    final known = (run.data['tools'] as List<dynamic>? ?? []).map((t) => (t as num).toInt());
    tools
      ..addAll(known)
      ..addAll([for (var t = 0; t < world; t++) t, if (stage.slot > 0) world])
      ..addAll([if (stage.isPost) ...List.generate(6, (i) => i)]);
    final won = (run.data['hearts'] as List<dynamic>? ?? []).length;
    maxHearts = run.options['hearts']?.toInt() ?? 4 + math.max(won, stage.isPost ? 6 : world);
    _hearts = maxHearts;
    tool = Tool.values[stage.slot > 0 || stage.isPost ? world : math.max(0, world - 1)];
    // A room may leave the hero a single tool.
    final only = run.options['tool']?.toInt();
    if (only != null) {
      tools
        ..clear()
        ..add(only);
      tool = Tool.values[only];
    }
    room = (run.from == 1 ? _passTo('P') : null) ?? map.start
      ..seen = true
      ..solved = true;
    checkRoom = room;
    _enter();
  }

  static List<String> layoutFor(StageSpec s) => s.isPost ? const ['S-P-Z'] : BladeStages.all[s.index];

  /// Marks the way to a room as done, with its keys taken and used, and
  /// returns the room. For rooms that start at the shrine.
  BladeRoom? _passTo(String letter) {
    final goal = map.rooms.where((r) => r.letter == letter).firstOrNull;
    if (goal == null) return null;
    final from = <BladeRoom, Door>{};
    for (final r in map.fromStart) {
      for (final d in r.doors) {
        if (d == null) continue;
        final o = d.other(r);
        if (!identical(o, map.start) && !from.containsKey(o)) from[o] = d;
      }
    }
    BladeRoom? at = goal;
    while (at != null) {
      at
        ..seen = true
        ..solved = true
        ..cleared = true;
      for (final (x, y) in at.find('Kk')) {
        at.taken.add((x, y));
        keys++;
      }
      at.reset();
      final door = from[at];
      if (door != null && !door.isOpen) {
        door.isOpen = true;
        if (door.kind == DoorKind.locked) keys--;
      }
      at = door?.other(at);
    }
    keys = math.max(0, keys);
    return goal;
  }

  final BladeMap map;
  late int world;
  late final SeededRng rng = SeededRng(stage.index * 977 + 5);
  late BladeRoom room;
  late BladeRoom checkRoom;

  /// The hero: 8 by 8 at the feet.
  final Body body = Body(86, 74, 8, 8);
  int dir = 2;
  final Set<int> tools = {};
  Tool tool = Tool.boomerang;
  int keys = 0;
  late int _hearts;
  @override
  late final int maxHearts;
  int safeSteps = 0;
  int swing = 0;
  int dash = 0;
  int dashWait = 0;
  int leap = 0;
  bool shield = false;
  double _kx = 0;
  double _ky = 0;
  double _lastX = 86;
  double _lastY = 74;
  (double, double)? hook;
  bool hooked = false;
  int walked = 0;
  final List<Beast> beasts = [];
  final List<Bolt> bolts = [];
  final List<Bomb> bombs = [];
  final List<(double, double, int)> blasts = [];
  final List<(double, double)> heartsOnFloor = [];
  Boomerang? thrown;
  Push? push;
  int _pushing = 0;
  int flame = 0;
  BladeBoss? fight;

  /// Boss Rush: fights left after this one.
  int rush = 0;

  /// Counters for the rules of challenge rooms.
  int swings = 0;
  int toolUses = 0;
  int dashes = 0;
  int beaten = 0;

  @override
  Map<String, int> get counts => {
    'swings': swings,
    'tools': toolUses,
    'dashes': dashes,
    'beaten': beaten,
    'rooms': map.rooms.where((r) => r.seen).length,
  };

  @override
  int get hearts => _hearts;
  @override
  (String, double)? get boss => fight?.bar;
  @override
  double get progress => stage.isPost ? rush / 6 : map.rooms.where((r) => r.seen).length / map.rooms.length;

  static const double roomW = BladeRoom.w * kBladeTile;
  static const double roomH = BladeRoom.h * kBladeTile;
  static const int swingSteps = 11;
  static const int dashSteps = 13;

  /// A press this shortly before it is possible still counts.
  static const int bufferSteps = 8;
  int _wantSwing = 0;
  int _wantDash = 0;
  static const int leapSteps = 26;

  bool get dark =>
      world == 3 && !room.solved && room.has('h') || run.options.containsKey('dark') && !'SP'.contains(room.letter);
  String at(int x, int y) => x < 0 || y < 0 || x >= BladeRoom.w || y >= BladeRoom.h ? '.' : room.tiles[y][x];

  bool _gateOpen(int x, int y) {
    for (final (d, door) in room.doors.indexed) {
      if (BladeRoom.gate(d) == (x, y)) return door?.isOpen ?? false;
    }
    return x < 0 || y < 0 || x >= BladeRoom.w || y >= BladeRoom.h;
  }

  /// Whether a walker is stopped here.
  bool blocked(int x, int y) {
    if (x <= 0 || y <= 0 || x >= BladeRoom.w - 1 || y >= BladeRoom.h - 1) return !_gateOpen(x, y);
    if (push != null && (x, y) == (push!.x + kDirs[push!.dir].$1, push!.y + kDirs[push!.dir].$2)) return true;
    return switch (at(x, y)) {
      '#' || 'x' || 'c' || 'o' || 'B' || 's' || 'm' || 'h' || 'g' || 't' => true,
      'D' => !room.solved,
      'k' => room.solved,
      _ => false,
    };
  }

  bool _gap(int x, int y) => '~_'.contains(at(x, y));
  bool _stopsShot(int x, int y) {
    if ((x <= 0 || y <= 0 || x >= BladeRoom.w - 1 || y >= BladeRoom.h - 1) && !_gateOpen(x, y)) return true;
    final g = at(x, y);
    return '#coBshgt'.contains(g) || (g == 'D' && !room.solved);
  }

  void _enter() {
    beasts.clear();
    bolts.clear();
    bombs.clear();
    blasts.clear();
    heartsOnFloor.clear();
    thrown = null;
    push = null;
    hook = null;
    hooked = false;
    if (!room.solved) room.reset();
    if (room.cleared) return;
    for (final (x, y) in room.find('12345')) {
      final g = room.tiles[y][x];
      _spawn(g == '5' ? 0 : int.parse(g) - 1, x * kBladeTile + 6, y * kBladeTile + 6, captain: g == '5');
    }
    for (var y = 0; y < BladeRoom.h; y++) {
      for (var x = 0; x < BladeRoom.w; x++) {
        if ('12345'.contains(room.tiles[y][x])) room.tiles[y][x] = '.';
      }
    }
    if (beasts.isNotEmpty) return;
    room.cleared = true;
    // Nothing to beat, nothing to work out: nothing to wait for.
    if (!room.isPuzzle && !room.has('t') && !room.solved) _solve(quiet: true);
  }

  static const Map<BeastKind, int> _strength = {
    BeastKind.wander: 2,
    BeastKind.chase: 2,
    BeastKind.spit: 2,
    BeastKind.rush: 3,
    BeastKind.guard: 3,
    BeastKind.hop: 2,
    BeastKind.mage: 2,
    BeastKind.split: 2,
  };

  void _spawn(int type, double x, double y, {bool captain = false, bool small = false}) {
    final usual = kBeasts[world][type];
    final up = run.master ? kBeastUpgrades[usual] : null;
    final kind = up?.to ?? usual;
    final size = captain ? 16.0 : (small ? 7.0 : 10.0);
    beasts.add(
      Beast(
        type,
        kind,
        Body(x - size / 2, y - size / 2, size, size),
        captain ? 8 + world + (up == null ? 0 : kMasterCaptain) : (small ? 1 : _strength[kind]! + (up?.hp ?? 0)),
        captain: captain,
        small: small,
        upgrade: up,
      )..timer = rng.nextInt(50),
    );
  }

  // --- one step --------------------------------------------------------------

  @override
  void step(StagePad pad) {
    if (safeSteps > 0) safeSteps--;
    if (dashWait > 0) dashWait--;
    if (swing > 0) swing--;
    if (flame > 0) flame--;
    if (pad.taps.any((t) => (t.dx - 90).abs() < 16 && (t.dy - 246).abs() < 16)) nextTool();
    _wantSwing = pad.aDown ? bufferSteps : math.max(0, _wantSwing - 1);
    _wantDash = pad.cDown ? bufferSteps : math.max(0, _wantDash - 1);
    if (hooked) {
      _pull();
    } else {
      _moveHero(pad);
      if (_wantSwing > 0 && swing == 0 && dash == 0 && leap == 0) {
        _wantSwing = 0;
        if (pad.thumbs) _faceNearest();
        swing = swingSteps + 4;
        swings++;
        cue(Sfx.whoosh);
      }
      if (pad.dDown) _useTool();
    }
    _strike();
    _movePush(pad);
    _moveHook();
    _moveBoomerang();
    _moveBombs();
    // A fifth slower for a person.
    if (!person || frame % 5 != 0) {
      _moveBolts();
      _moveBeasts();
    }
    _touch();
    if (room.letter == 'Z') _boss();
    if (!room.cleared && beasts.isEmpty) {
      room.cleared = true;
      if (!room.isPuzzle) _solve();
    }
    if (!room.solved && room.isPuzzle && _puzzleDone()) _solve();
    _leave();
  }

  /// Turns to a creature within reach when none is in front.
  void _faceNearest() {
    final near = [
      for (final e in beasts)
        if (!e.hidden && (e.body.cx - body.cx).abs() < 26 && (e.body.cy - body.cy).abs() < 26)
          (e.body.cx - body.cx, e.body.cy - body.cy),
    ];
    if (near.isEmpty) return;
    int way((double, double) d) => d.$1.abs() > d.$2.abs() ? (d.$1 > 0 ? 1 : 3) : (d.$2 > 0 ? 2 : 0);
    if (near.any((d) => way(d) == dir)) return;
    near.sort((a, b) => (a.$1 * a.$1 + a.$2 * a.$2).compareTo(b.$1 * b.$1 + b.$2 * b.$2));
    dir = way(near.first);
  }

  void nextTool() {
    final own = [
      for (final t in Tool.values)
        if (tools.contains(t.index)) t,
    ];
    if (own.isEmpty) return;
    tool = own[(own.indexOf(tool) + 1) % own.length];
    cue(Sfx.tick);
  }

  bool get hasTool => tools.contains(tool.index);

  TileCollider get _walls => TileCollider(kBladeTile, solid: blocked);

  void _moveHero(StagePad pad) {
    if (_wantDash > 0 && dashWait == 0 && leap == 0) {
      _wantDash = 0;
      dash = dashSteps;
      dashes++;
      dashWait = 36;
      cue(Sfx.whoosh, haptic: Haptic.light);
    }
    shield = pad.b && swing == 0 && dash == 0 && leap == 0;
    var dx = pad.x;
    var dy = pad.y;
    if (dx != 0 && dy != 0) {
      dx *= 0.707;
      dy *= 0.707;
    }
    // Keeps facing one way while strafing on the diagonal, and while shielding.
    if (!shield && swing == 0 && (pad.x != 0 || pad.y != 0) && leap == 0) {
      final (fx, fy) = kDirs[dir];
      if (fx * pad.x + fy * pad.y <= 0 || (pad.x == 0) != (pad.y == 0)) {
        dir = pad.x != 0 ? (pad.x > 0 ? 1 : 3) : (pad.y > 0 ? 2 : 0);
      }
    }
    final (fx, fy) = kDirs[dir];
    var speed = 66.0;
    if (leap > 0) {
      leap--;
      dx = fx.toDouble();
      dy = fy.toDouble();
      speed = 3 * kBladeTile / (leapSteps * kStep);
    } else if (dash > 0) {
      dash--;
      if (dx == 0 && dy == 0) {
        dx = fx.toDouble();
        dy = fy.toDouble();
      }
      speed = 190;
    } else if (shield) {
      speed = 34;
    } else if (swing > 4) {
      speed = 26;
    }
    if (dx != 0 || dy != 0) walked++;
    final ox = body.x;
    final oy = body.y;
    final hitX = _walls.moveX(body, dx * speed * kStep + _kx);
    final hitY = _walls.moveY(body, dy * speed * kStep + _ky) != 0;
    _kx *= 0.8;
    _ky *= 0.8;
    if (leap == 0) _slideAroundCorners(pad, hitX: hitX, hitY: hitY);
    _pushBlocks(pad, hitX: hitX, hitY: hitY);
    // Water and pits: a dash stops at the edge, a step in is a splash.
    final tx = (body.cx / kBladeTile).floor();
    final ty = (body.cy / kBladeTile).floor();
    if (leap == 0 && _gap(tx, ty)) {
      bool dry(double x, double y) =>
          !_gap(((x + body.w / 2) / kBladeTile).floor(), ((y + body.h / 2) / kBladeTile).floor());
      if (pad.thumbs && dash == 0 && dry(ox, oy)) {
        // A person stops at the edge, or walks along it.
        final (nx, ny) = (body.x, body.y);
        body
          ..x = dry(nx, oy) ? nx : ox
          ..y = !dry(nx, oy) && dry(ox, ny) ? ny : oy;
      } else if (dash > 0 || shield) {
        body
          ..x = ox
          ..y = oy;
        dash = 0;
      } else {
        puff(body.cx, body.cy, at(tx, ty) == '~' ? 11 : 2, count: 12, sfx: Sfx.whoosh);
        body
          ..x = _lastX
          ..y = _lastY;
        hurt(push: false);
      }
    } else if (leap == 0) {
      final free = [
        (-3.0, -3.0),
        (11.0, -3.0),
        (-3.0, 11.0),
        (11.0, 11.0),
      ].every((o) => !_gap(((body.x + o.$1) / kBladeTile).floor(), ((body.y + o.$2) / kBladeTile).floor()));
      if (free) {
        _lastX = body.x;
        _lastY = body.y;
      }
      if (at(tx, ty) == '^' && dash == 0) hurt();
    }
  }

  /// Helps through doors and gaps one tile wide.
  void _slideAroundCorners(StagePad pad, {required bool hitX, required bool hitY}) {
    if (hitX && pad.y == 0 && pad.x != 0) {
      final tx = ((pad.x > 0 ? body.right + 2 : body.x - 2) / kBladeTile).floor();
      final mid = (body.cy / kBladeTile).floor();
      if (!blocked(tx, mid)) {
        body.y += ((mid + 0.5) * kBladeTile - body.cy).clamp(-0.8, 0.8);
      }
    }
    if (hitY && pad.x == 0 && pad.y != 0) {
      final ty = ((pad.y > 0 ? body.bottom + 2 : body.y - 2) / kBladeTile).floor();
      final mid = (body.cx / kBladeTile).floor();
      if (!blocked(mid, ty)) {
        body.x += ((mid + 0.5) * kBladeTile - body.cx).clamp(-0.8, 0.8);
      }
    }
  }

  void _pushBlocks(StagePad pad, {required bool hitX, required bool hitY}) {
    final way = hitX && pad.x != 0 && pad.y == 0
        ? (pad.x > 0 ? 1 : 3)
        : hitY && pad.y != 0 && pad.x == 0
        ? (pad.y > 0 ? 2 : 0)
        : -1;
    if (way < 0 || push != null || dash > 0) {
      _pushing = 0;
      return;
    }
    final (dx, dy) = kDirs[way];
    final bx = (body.cx / kBladeTile).floor() + dx;
    final by = (body.cy / kBladeTile).floor() + dy;
    if (at(bx, by) != 'B' || room.solved) {
      _pushing = 0;
      return;
    }
    if (++_pushing < 14) return;
    _pushing = 0;
    final to = at(bx + dx, by + dy);
    if (to != '.' && to != 'T') return;
    if (bx + dx <= 0 || by + dy <= 0 || bx + dx >= BladeRoom.w - 1 || by + dy >= BladeRoom.h - 1) return;
    push = Push(bx, by, way);
    room.tiles[by][bx] = plates.contains((bx, by)) ? 'T' : '.';
    cue(Sfx.bump);
  }

  /// Where the blocks of this room belong.
  Set<(int, int)> get plates => {
    for (final (y, r) in BladeRooms.all[room.letter]!.indexed)
      for (var x = 0; x < r.length; x++)
        if (r[x] == 'T') (x + 1, y + 1),
  };

  void _movePush(StagePad pad) {
    final p = push;
    if (p == null) return;
    if (++p.steps < 12) return;
    final (dx, dy) = kDirs[p.dir];
    room.tiles[p.y + dy][p.x + dx] = 'B';
    push = null;
    if (plates.contains((p.x + dx, p.y + dy))) cue(Sfx.chime3);
  }

  bool _puzzleDone() {
    if (plates.any((t) => at(t.$1, t.$2) != 'B')) return false;
    return room.find('smh').every(room.lit.contains);
  }

  void _solve({bool quiet = false}) {
    room.solved = true;
    if (!quiet) cue(Sfx.success);
    for (final d in room.doors) {
      if (d != null && d.kind == DoorKind.shut && identical(d.guard, room)) d.isOpen = true;
    }
  }

  // --- sword and tools ---------------------------------------------------------

  /// Where the sword is, while it is out.
  Body? get blade {
    if (swing <= 4) return null;
    final (dx, dy) = kDirs[dir];
    const long = 13.0;
    const wide = 18.0;
    return dx != 0
        ? Body(dx > 0 ? body.right - 1 : body.x + 1 - long, body.cy - wide / 2, long, wide)
        : Body(body.cx - wide / 2, dy > 0 ? body.bottom - 1 : body.y + 1 - long, wide, long);
  }

  void _strike() {
    final b = blade;
    if (b == null) return;
    _hitTiles(b, sword: true);
    for (final e in beasts.toList()) {
      if (b.overlaps(e.body)) _hitBeast(e, 1, body.cx, body.cy);
    }
    fight?.struck(b, 1);
    for (final s in bolts) {
      if (!s.friendly && s.size < 9 && b.touches(s.x - 3, s.y - 3, 6, 6)) {
        s.life = 0;
        puff(s.x, s.y, 4, count: 5, sfx: Sfx.tick);
      }
    }
  }

  void _hitTiles(Body b, {bool sword = false, bool magic = false, bool fire = false}) {
    for (var x = (b.x / kBladeTile).floor(); x <= (b.right / kBladeTile).floor(); x++) {
      for (var y = (b.y / kBladeTile).floor(); y <= (b.bottom / kBladeTile).floor(); y++) {
        final g = at(x, y);
        final cx = (x + 0.5) * kBladeTile;
        final cy = (y + 0.5) * kBladeTile;
        if (g == 'o' && !fire) {
          room.tiles[y][x] = '.';
          score += 5;
          puff(cx, cy, 15, sfx: Sfx.pop);
          if (rng.nextInt(6) == 0) heartsOnFloor.add((cx, cy));
        }
        final on = (g == 's' && !fire) || (g == 'm' && magic) || (g == 'h' && fire);
        if (on && room.lit.add((x, y))) {
          puff(cx, cy, g == 'h' ? 6 : 10, count: 10, sfx: Sfx.chime2);
        }
      }
    }
  }

  void _useTool() {
    if (!hasTool || leap > 0 || dash > 0) return;
    final (dx, dy) = kDirs[dir];
    switch (tool) {
      case Tool.boomerang:
        if (thrown != null) return;
        thrown = Boomerang(body.cx, body.cy, dx.toDouble(), dy.toDouble());
        toolUses++;
        cue(Sfx.whoosh);
      case Tool.bombs:
        if (bombs.isNotEmpty) return;
        bombs.add(Bomb(body.cx + dx * 9, body.cy + dy * 9));
        toolUses++;
        cue(Sfx.tick);
      case Tool.grapple:
        if (hook != null) return;
        hook = (body.cx, body.cy);
        toolUses++;
        cue(Sfx.whoosh);
      case Tool.lantern:
        flame = 16;
        toolUses++;
        final f = Body(body.cx + dx * 13 - 7, body.cy + dy * 13 - 7, 14, 14);
        _hitTiles(f, fire: true);
        for (final e in beasts.toList()) {
          if (f.overlaps(e.body)) _hitBeast(e, 1, body.cx, body.cy, through: true);
        }
        fight?.tooled(Tool.lantern, f);
        cue(Sfx.pop);
      case Tool.boots:
        leap = leapSteps;
        toolUses++;
        cue(Sfx.select);
      case Tool.rod:
        if (bolts.where((b) => b.friendly).length > 1) return;
        bolts.add(Bolt(body.cx, body.cy, dx * 170, dy * 170, life: 60, magic: true, friendly: true));
        toolUses++;
        cue(Sfx.chime4);
    }
  }

  void _moveBoomerang() {
    final t = thrown;
    if (t == null) return;
    t.steps++;
    const speed = 175 * kStep;
    if (t.back) {
      final dx = body.cx - t.x;
      final dy = body.cy - t.y;
      final d = math.max(0.1, math.sqrt(dx * dx + dy * dy));
      t
        ..x += dx / d * speed
        ..y += dy / d * speed;
      if (d < 7) thrown = null;
    } else {
      t
        ..x += t.dx * speed
        ..y += t.dy * speed;
      final tx = (t.x / kBladeTile).floor();
      final ty = (t.y / kBladeTile).floor();
      if (t.steps * speed > Boomerang.reach || _stopsShot(tx, ty) || at(tx, ty) == 'x') t.back = true;
    }
    final b = Body(t.x - 5, t.y - 5, 10, 10);
    _hitTiles(b);
    for (final e in beasts) {
      if (e.stun < 60 && b.overlaps(e.body) && !e.hidden) {
        e.stun = 100;
        puff(t.x, t.y, 7, count: 5, sfx: Sfx.bump);
        t.back = true;
      }
    }
    fight?.tooled(Tool.boomerang, b);
    // Brings things back.
    _pickAt(b);
  }

  void _moveHook() {
    final h = hook;
    if (h == null || hooked) return;
    final (dx, dy) = kDirs[dir];
    final n = (h.$1 + dx * 230 * kStep, h.$2 + dy * 230 * kStep);
    final tx = (n.$1 / kBladeTile).floor();
    final ty = (n.$2 / kBladeTile).floor();
    final far = (n.$1 - body.cx).abs() + (n.$2 - body.cy).abs() > 8.6 * kBladeTile;
    hook = n;
    if (at(tx, ty) == 'g') {
      hooked = true;
      cue(Sfx.bump, haptic: Haptic.light);
      return;
    }
    final tip = Body(n.$1 - 4, n.$2 - 4, 8, 8);
    for (final e in beasts) {
      if (tip.overlaps(e.body) && !e.hidden) {
        // Pulls the creature closer.
        e
          ..stun = 70
          ..kx = -dx * 5.0
          ..ky = -dy * 5.0;
        hook = null;
        cue(Sfx.bump);
        return;
      }
    }
    if (fight?.tooled(Tool.grapple, tip) ?? false) {
      hook = null;
      return;
    }
    if (far || _stopsShot(tx, ty) || at(tx, ty) == 'x') hook = null;
  }

  /// Flies to the post, over water and pits.
  void _pull() {
    final (dx, dy) = kDirs[dir];
    final (hx, hy) = hook!;
    final gx = (hx / kBladeTile).floor() - dx;
    final gy = (hy / kBladeTile).floor() - dy;
    final tx = (gx + 0.5) * kBladeTile - body.w / 2;
    final ty = (gy + 0.5) * kBladeTile - body.h / 2;
    const s = 220 * kStep;
    body
      ..x += (tx - body.x).clamp(-s, s)
      ..y += (ty - body.y).clamp(-s, s);
    if ((body.x - tx).abs() + (body.y - ty).abs() < 0.5) {
      hook = null;
      hooked = false;
      if (_gap(gx, gy)) {
        body
          ..x = _lastX
          ..y = _lastY;
      }
    }
  }

  void _moveBombs() {
    for (final b in bombs.toList()) {
      if (--b.fuse > 0) continue;
      blasts.add((b.x, b.y, 16));
      cue(Sfx.bump, shake: 3, haptic: Haptic.heavy);
      puff(b.x, b.y, 6, count: 20);
      final area = Body(b.x - 20, b.y - 20, 40, 40);
      for (var x = 0; x < BladeRoom.w; x++) {
        for (var y = 0; y < BladeRoom.h; y++) {
          if (at(x, y) == 'c' && area.touches(x * kBladeTile, y * kBladeTile, kBladeTile, kBladeTile)) {
            room.tiles[y][x] = '.';
          }
        }
      }
      for (var d = 0; d < 4; d++) {
        final door = room.doors[d];
        final (gx, gy) = BladeRoom.gate(d);
        if (door?.kind == DoorKind.cracked &&
            !door!.isOpen &&
            area.touches(gx * kBladeTile, gy * kBladeTile, kBladeTile, kBladeTile)) {
          door.isOpen = true;
          cue(Sfx.success);
        }
      }
      _hitTiles(area);
      for (final e in beasts.toList()) {
        if (area.overlaps(e.body)) _hitBeast(e, 3, b.x, b.y, through: true);
      }
      fight?.tooled(Tool.bombs, area);
      if (area.overlaps(body)) hurt();
    }
    bombs.removeWhere((b) => b.fuse <= 0);
    for (var i = 0; i < blasts.length; i++) {
      blasts[i] = (blasts[i].$1, blasts[i].$2, blasts[i].$3 - 1);
    }
    blasts.removeWhere((b) => b.$3 <= 0);
  }

  void _moveBolts() {
    // A copy: a last heart lost, or a beaten boss, clears the list.
    for (final s in bolts.toList()) {
      s
        ..x += s.vx * kStep
        ..y += s.vy * kStep
        ..life -= 1;
      final tx = (s.x / kBladeTile).floor();
      final ty = (s.y / kBladeTile).floor();
      final r = s.size / 2;
      if (s.friendly) {
        final b = Body(s.x - 4, s.y - 4, 8, 8);
        _hitTiles(b, magic: s.magic);
        for (final e in beasts.toList()) {
          if (b.overlaps(e.body) && !e.hidden) {
            _hitBeast(e, 1, s.x - s.vx, s.y - s.vy, through: true);
            s.life = 0;
          }
        }
        if (fight?.tooled(Tool.rod, b) ?? false) s.life = 0;
      } else if (body.touches(s.x - r, s.y - r, s.size, s.size)) {
        // The shield stops what comes from the front.
        final (fx, fy) = kDirs[dir];
        if (shield && fx * s.vx + fy * s.vy < 0) {
          s.life = 0;
          puff(s.x, s.y, 3, count: 5, sfx: Sfx.tick);
        } else if (dash == 0 && leap == 0) {
          s.life = 0;
          hurt();
        }
      }
      if (_stopsShot(tx, ty) || at(tx, ty) == 'm') s.life = 0;
    }
    bolts.removeWhere((s) => s.life <= 0);
  }

  // --- creatures ----------------------------------------------------------------

  bool _beastWall(int x, int y) =>
      x <= 0 ||
      y <= 0 ||
      x >= BladeRoom.w - 1 ||
      y >= BladeRoom.h - 1 ||
      blocked(x, y) ||
      _gap(x, y) ||
      at(x, y) == '^';

  /// Moves a creature; true when something stopped it.
  bool _go(Beast e, double vx, double vy) {
    final c = TileCollider(kBladeTile, solid: _beastWall);
    final a = c.moveX(e.body, vx);
    final b = c.moveY(e.body, vy) != 0;
    return a || b;
  }

  void _moveBeasts() {
    for (final e in beasts.toList()) {
      if (e.flash > 0) e.flash--;
      if (e.kx.abs() + e.ky.abs() > 0.2) {
        _go(e, e.kx, e.ky);
        e
          ..kx *= 0.8
          ..ky *= 0.8;
      }
      if (e.stun > 0) {
        e.stun--;
        continue;
      }
      e.timer++;
      final b = e.body;
      final dx = body.cx - b.cx;
      final dy = body.cy - b.cy;
      final dist = math.max(1, math.sqrt(dx * dx + dy * dy));
      final toward = dx.abs() > dy.abs() ? (dx > 0 ? 1 : 3) : (dy > 0 ? 2 : 0);
      final up = e.upgrade;
      final fast = (e.captain ? 1.2 : 1.0) * (up?.speed ?? 1);
      final warn = up?.warn ?? 1;
      final shots = up?.shots ?? 1;
      switch (e.kind) {
        case BeastKind.wander || BeastKind.split || BeastKind.guard:
          if (e.timer % 60 == 0 || e.timer == 1) e.dir = rng.nextInt(3) == 0 ? rng.nextInt(4) : toward;
          final v = (e.kind == BeastKind.guard ? 24 : 28) * fast * kStep;
          if (_go(e, kDirs[e.dir].$1 * v, kDirs[e.dir].$2 * v)) e.dir = (e.dir + 1 + rng.nextInt(3)) % 4;
        case BeastKind.chase:
          e.dir = toward;
          final v = (dist < 80 ? 34 : 18) * fast * kStep;
          _go(e, dx / dist * v, dy / dist * v);
        case BeastKind.spit:
          e.dir = toward;
          final beat = e.timer % 130;
          e.mode = beat > 129 - 29 * warn ? 1 : 0;
          if (beat == 129) {
            if (shots == 1) _spit(b.cx, b.cy, dx / dist * 74, dy / dist * 74);
            for (var i = 0; shots > 1 && i < shots; i++) {
              final way = math.atan2(dy, dx) + (i - shots ~/ 2) * 0.4;
              _spit(b.cx, b.cy, math.cos(way) * 74, math.sin(way) * 74);
            }
          }
        case BeastKind.rush:
          switch (e.mode) {
            case 0:
              if (e.timer % 50 == 0) e.dir = rng.nextInt(4);
              if (_go(e, kDirs[e.dir].$1 * 20 * kStep, kDirs[e.dir].$2 * 20 * kStep)) e.dir = (e.dir + 1) % 4;
              if ((dx.abs() < 8 || dy.abs() < 8) && dist < 100 && e.timer > 40) {
                e
                  ..mode = 1
                  ..dir = toward
                  ..timer = 0;
              }
            case 1:
              if (e.timer > 28 * warn) e.mode = 2;
            default:
              final v = 128 * fast * kStep;
              if (_go(e, kDirs[e.dir].$1 * v, kDirs[e.dir].$2 * v)) {
                e
                  ..mode = 0
                  ..timer = 0
                  ..stun = 45;
              }
          }
        case BeastKind.hop:
          final beat = e.timer % 84;
          e.dir = beat == 52 ? toward : e.dir;
          e
            ..mode = beat > 36 && beat <= 52 ? 1 : (beat > 52 ? 2 : 0)
            ..lift = beat > 52 ? math.sin((beat - 52) / 32 * math.pi) * 12 : 0;
          if (beat == 53) {
            e
              ..kx = 0
              ..ky = 0;
          }
          if (e.mode == 2) {
            final v = math.min(1, dist / 40) * 62 * fast * kStep;
            _go(e, dx / dist * v, dy / dist * v);
          }
        case BeastKind.mage:
          final beat = e.timer % 190;
          e.dir = toward;
          if (beat == 100) {
            puff(b.cx, b.cy, 12);
            final spots = [
              for (var x = 2; x < BladeRoom.w - 2; x++)
                for (var y = 2; y < BladeRoom.h - 2; y++)
                  if (at(x, y) == '.' &&
                      ((x + 0.5) * kBladeTile - body.cx).abs() + ((y + 0.5) * kBladeTile - body.cy).abs() > 48)
                    (x, y),
            ];
            if (spots.isNotEmpty) {
              final (x, y) = rng.pick(spots);
              b
                ..x = x * kBladeTile + 1
                ..y = y * kBladeTile + 1;
            }
          }
          e.mode = beat < 100 ? (beat > 60 - 30 * warn && beat < 60 ? 1 : 0) : (beat < 130 ? 3 : 0);
          if (beat == 60) {
            for (final a in shots > 1 ? const [-0.7, -0.35, 0.0, 0.35, 0.7] : const [-0.35, 0.0, 0.35]) {
              final way = math.atan2(dy, dx) + a;
              _spit(b.cx, b.cy, math.cos(way) * 66, math.sin(way) * 66);
            }
          }
      }
      if (!e.hidden && e.lift < 4 && body.overlaps(b) && dash == 0 && leap == 0) {
        final (fx, fy) = kDirs[dir];
        if (shield && fx * -dx + fy * -dy > 0) {
          e
            ..kx = fx * 2.5
            ..ky = fy * 2.5;
        } else {
          hurt(fromX: b.cx, fromY: b.cy);
        }
      }
    }
  }

  void _spit(double x, double y, double vx, double vy) {
    bolts.add(Bolt(x, y, vx, vy));
    cue(Sfx.pop);
  }

  void _hitBeast(Beast e, int damage, double fromX, double fromY, {bool through = false}) {
    if (e.flash > 0 || e.hidden || e.lift > 5) return;
    final dx = e.body.cx - fromX;
    final dy = e.body.cy - fromY;
    final d = math.max(1, math.sqrt(dx * dx + dy * dy));
    final (fx, fy) = kDirs[e.dir];
    if (e.kind == BeastKind.guard && e.stun == 0 && !through && (fx * dx + fy * dy) / d < -0.5) {
      // Clang: the shield holds.
      e.flash = 12;
      _kx = -dx / d * 2;
      _ky = -dy / d * 2;
      cue(Sfx.tick);
      return;
    }
    e
      ..hp -= damage
      ..flash = 14
      ..kx = dx / d * (e.captain ? 1.2 : 3.2)
      ..ky = dy / d * (e.captain ? 1.2 : 3.2);
    cue(Sfx.bump, freeze: 3);
    if (e.hp > 0) return;
    beasts.remove(e);
    beaten++;
    score += e.captain ? 200 : 40;
    puff(e.body.cx, e.body.cy, 4, count: 12, sfx: Sfx.pop, freeze: 3);
    if (e.kind == BeastKind.split && !e.small) {
      for (final s in const [-1, 1]) {
        _spawn(e.type, (e.body.cx + s * 6).clamp(18, roomW - 18), e.body.cy, small: true);
      }
    } else if (rng.nextInt(5) == 0 || e.captain) {
      heartsOnFloor.add((e.body.cx, e.body.cy));
    }
  }

  // --- things on the floor --------------------------------------------------------

  void _touch() {
    _pickAt(body);
    heartsOnFloor.removeWhere((h) {
      if (!body.touches(h.$1 - 6, h.$2 - 6, 12, 12) || _hearts == maxHearts) return false;
      _hearts++;
      puff(h.$1, h.$2, 5, count: 6, sfx: Sfx.chime3);
      return true;
    });
    final tx = (body.cx / kBladeTile).floor();
    final ty = (body.cy / kBladeTile).floor();
    // Chests are opened by walking against them.
    for (final (dx, dy) in kDirs) {
      final x = tx + dx;
      final y = ty + dy;
      final near = body.touches(x * kBladeTile - 1, y * kBladeTile - 1, kBladeTile + 2, kBladeTile + 2);
      if (!near) continue;
      if (at(x, y) == 't') {
        _take(x, y);
        tools.add(world);
        tool = Tool.values[world];
        run.data['tools'] = (tools.toList()..sort());
        if (!room.isPuzzle && !room.solved) _solve(quiet: true);
        puff((x + 0.5) * kBladeTile, (y + 0.5) * kBladeTile, 7, count: 24, sfx: Sfx.levelUp, freeze: 20);
        say(90, 40, '${tool.name.toUpperCase()}!', color: 7);
      } else if (at(x, y) == 'k' && room.solved) {
        _key(x, y);
      }
    }
    if (at(tx, ty) == 'P' && !identical(checkRoom, room)) {
      checkRoom = room;
      room.solved = true;
      _hearts = maxHearts;
      puff(body.cx, body.cy, 8, count: 18, sfx: Sfx.levelUp);
    }
    if (at(tx, ty) == 'X') {
      won = true;
      puff(body.cx, body.cy, 7, count: 24, sfx: Sfx.levelUp);
    }
    for (var d = 0; d < 4; d++) {
      final door = room.doors[d];
      final (gx, gy) = BladeRoom.gate(d);
      if (door == null || door.isOpen || door.kind != DoorKind.locked || keys == 0) continue;
      if (body.touches(gx * kBladeTile - 2, gy * kBladeTile - 2, kBladeTile + 4, kBladeTile + 4)) {
        keys--;
        door.isOpen = true;
        cue(Sfx.success);
        puff((gx + 0.5) * kBladeTile, (gy + 0.5) * kBladeTile, 7);
      }
    }
  }

  void _take(int x, int y) {
    room.tiles[y][x] = '.';
    room.taken.add((x, y));
  }

  void _key(int x, int y) {
    _take(x, y);
    keys++;
    puff((x + 0.5) * kBladeTile, (y + 0.5) * kBladeTile, 7, count: 14, sfx: Sfx.chime5);
    say((x + 0.5) * kBladeTile, y * kBladeTile - 6, 'KEY', color: 7);
  }

  void _pickAt(Body b) {
    for (var x = (b.x / kBladeTile).floor(); x <= ((b.right - 0.01) / kBladeTile).floor(); x++) {
      for (var y = (b.y / kBladeTile).floor(); y <= ((b.bottom - 0.01) / kBladeTile).floor(); y++) {
        final cx = (x + 0.5) * kBladeTile;
        final cy = (y + 0.5) * kBladeTile;
        switch (at(x, y)) {
          case 'K':
            _key(x, y);
          case '*':
            _take(x, y);
            secrets |= 1 << map.shards.indexWhere((s) => identical(s.$1, room) && s.$2 == x && s.$3 == y);
            puff(cx, cy, 10, count: 20, sfx: Sfx.star, freeze: 6);
            say(cx, cy - 10, 'ECHO SHARD', color: 10);
          case '+':
            if (_hearts < maxHearts) {
              _take(x, y);
              _hearts = math.min(maxHearts, _hearts + 2);
              puff(cx, cy, 5, count: 10, sfx: Sfx.chime3);
            }
        }
      }
    }
  }

  // --- going from room to room -------------------------------------------------------

  void _leave() {
    final d = body.cy < 3 ? 0 : (body.cx > roomW - 3 ? 1 : (body.cy > roomH - 3 ? 2 : (body.cx < 3 ? 3 : -1)));
    if (d < 0) return;
    final door = room.doors[d];
    if (door == null || !door.isOpen) return;
    room = door.other(room)..seen = true;
    final (gx, gy) = BladeRoom.gate((d + 2) % 4);
    final (dx, dy) = kDirs[d];
    body
      ..x = (gx + 0.5 + dx) * kBladeTile - 4
      ..y = (gy + 0.5 + dy) * kBladeTile - 4;
    _lastX = body.x;
    _lastY = body.y;
    dash = 0;
    leap = 0;
    slideFrom = d;
    slideAt = frame;
    _enter();
  }

  /// For the view: from which side the room was entered, and when.
  int slideFrom = -1;
  int slideAt = -100;

  // --- trouble -------------------------------------------------------------------------

  void hurt({double? fromX, double? fromY, bool push = true}) {
    if (safeSteps > 0 || won) return;
    hits++;
    _hearts--;
    safeSteps = mercy(66);
    puff(body.cx, body.cy, 5, count: 10, sfx: Sfx.fail, shake: 2, freeze: 5);
    if (push && fromX != null && fromY != null) {
      final dx = body.cx - fromX;
      final dy = body.cy - fromY;
      final d = math.max(1, math.sqrt(dx * dx + dy * dy));
      _kx = dx / d * 3.4;
      _ky = dy / d * 3.4;
    }
    if (_hearts <= 0) _toCheckpoint();
  }

  void _toCheckpoint() {
    falls++;
    _hearts = maxHearts;
    safeSteps = mercy(90);
    if (fight != null) {
      for (final d in room.doors) {
        d?.isOpen = true;
      }
    }
    fight = null;
    room = checkRoom;
    if (stage.isPost) world = rush = 0;
    body
      ..x = 86
      ..y = 90;
    _lastX = body.x;
    _lastY = body.y;
    _kx = 0;
    _ky = 0;
    _enter();
  }

  // --- the boss ---------------------------------------------------------------------------

  void _boss() {
    if (fight == null) {
      fight = BladeBoss(this, world);
      for (final d in room.doors) {
        d?.isOpen = false;
      }
      cue(Sfx.bump, shake: 2);
    }
    fight!.step();
  }

  void bossBeaten() {
    if (stage.isPost && rush < 5) {
      rush++;
      world = rush;
      _hearts = math.min(maxHearts, _hearts + 3);
      fight = BladeBoss(this, world);
      return;
    }
    if (!stage.isPost) {
      final won = {...(run.data['hearts'] as List<dynamic>? ?? []).map((w) => (w as num).toInt()), world};
      run.data['hearts'] = won.toList()..sort();
    }
    won = true;
  }

  /// Wind or water moves the hero, unless it dashes or leaps.
  void drift(double dx, double dy) {
    if (dash > 0 || leap > 0 || hooked) return;
    _walls
      ..moveX(body, dx)
      ..moveY(body, dy);
  }

  /// Test hook: goes straight to a room.
  void visit(String letter, {double x = 90, double y = 78}) {
    room = map.rooms.firstWhere((r) => r.letter == letter)..seen = true;
    body
      ..x = x - 4
      ..y = y - 4;
    _lastX = body.x;
    _lastY = body.y;
    _enter();
  }
}
