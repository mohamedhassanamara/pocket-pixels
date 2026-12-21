import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/palette.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/core/pixel/sprites.dart';
import 'package:pocket_pixels/games/brick_bounce/brick_bounce_levels.dart';
import 'package:pocket_pixels/games/brick_bounce/brick_bounce_logic.dart';
import 'package:pocket_pixels/games/brick_bounce/brick_bounce_sprites.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// Final numbers of a run, handed to the widget which builds the result.
class BrickOutcome {
  const BrickOutcome({required this.completed, required this.score, required this.lives, required this.bricks});

  final bool completed;
  final int score;
  final int lives;
  final int bricks;
}

/// Renders a [BrickWorld] and forwards its events as sound and juice.
class BrickBounceFlame extends FlameGame {
  BrickBounceFlame({
    required this.config,
    required this.onFeedback,
    required this.onScore,
    required this.onDone,
    required this.reduceMotion,
  }) : sim = BrickWorld(BrickLevels.generate(config), seed: config.seed, timeLimit: config.isEndless ? 1e9 : 270);

  final LevelConfig config;
  final BrickWorld sim;
  final void Function(Sfx sfx, Haptic? haptic) onFeedback;
  final void Function(int score, double progress) onScore;
  final void Function(BrickOutcome outcome) onDone;
  final bool reduceMotion;

  static const _maxParticles = 48;
  static const _brickSrc = Rect.fromLTWH(0, 0, 16, 8);
  static const _ballRect = Rect.fromLTWH(0, 0, BB.ball, BB.ball);
  static const _powerRect = Rect.fromLTWH(0, 0, PowerUp.w, PowerUp.h);
  static const _heartRect = Rect.fromLTWH(0, 0, 7, 6);
  static const _dot = Rect.fromLTWH(0, 0, 2, 2);
  static const _fullRect = Rect.fromLTWH(0, 0, BB.width, BB.height);
  static const _breakFrames = [
    Rect.fromLTWH(-1, 0, 3, 1),
    Rect.fromLTWH(-3, -1, 7, 3),
    Rect.fromLTWH(-5, -2, 11, 5),
    Rect.fromLTWH(-7, -3, 15, 7),
  ];
  static final _walls = [
    const Rect.fromLTWH(0, BB.top - 3, BB.width, 3),
    const Rect.fromLTWH(0, BB.top, BB.wallL, BB.height - BB.top),
    const Rect.fromLTWH(BB.wallR, BB.top, BB.width - BB.wallR, BB.height - BB.top),
  ];

  final Paint _paint = Paint()
    ..isAntiAlias = false
    ..filterQuality = FilterQuality.none;
  final Paint _flashPaint = Paint()..isAntiAlias = false;

  final Float64List _px = Float64List(_maxParticles);
  final Float64List _py = Float64List(_maxParticles);
  final Float64List _pvx = Float64List(_maxParticles);
  final Float64List _pvy = Float64List(_maxParticles);
  final Float64List _plife = Float64List(_maxParticles);
  final Int32List _pcol = Int32List(_maxParticles);
  int _nextParticle = 0;

  late List<Rect> _brickDst;
  late List<List<ui.Image>> _brickImgs; // per brick, indexed by hp left
  late List<bool> _wasAlive;
  late ui.Image _paddleImg;
  late ui.Image _wideImg;
  late ui.Image _ballImg;
  late ui.Image _heartImg;
  late Rect _paddleSrc;
  late Rect _wideSrc;
  final Map<PowerKind, ui.Image> _powerImgs = {};

  double _shakeTime = 0;
  double _shakeAmp = 0;
  double _flashTime = 0;
  double _finishDelay = -1;
  double _clock = 0;
  int _stage = 0;
  int _lastScore = -1;
  int _lastBroken = -1;
  bool _done = false;

  @override
  Color backgroundColor() => pc(P.navy);

  @override
  Future<void> onLoad() async {
    final atlas = SpriteAtlas.instance;
    _paddleImg = atlas.image(BrickSprites.paddle);
    _wideImg = atlas.image(BrickSprites.paddleWide);
    _ballImg = atlas.image(BrickSprites.ball);
    _heartImg = atlas.image(Sprites.heart);
    _paddleSrc = Rect.fromLTWH(0, 0, _paddleImg.width.toDouble(), _paddleImg.height.toDouble());
    _wideSrc = Rect.fromLTWH(0, 0, _wideImg.width.toDouble(), _wideImg.height.toDouble());
    for (final e in BrickSprites.powers.entries) {
      _powerImgs[e.key] = atlas.image(e.value);
    }
    _bindLayout();
  }

  void _bindLayout() {
    final atlas = SpriteAtlas.instance;
    final bricks = sim.bricks;
    _brickDst = [for (final b in bricks) Rect.fromLTWH(b.left, b.top, 16, 8)];
    _wasAlive = [for (final _ in bricks) true];
    _brickImgs = [
      for (final b in bricks)
        switch (b.spec.kind) {
          BrickChars.wall => [atlas.image(BrickSprites.wall)],
          BrickChars.steel => [for (final s in BrickSprites.steel) atlas.image(s)],
          BrickChars.gold => [for (final s in BrickSprites.gold) atlas.image(s)],
          _ => [atlas.image(BrickSprites.colour[b.spec.kind]!), atlas.image(BrickSprites.colour[b.spec.kind]!)],
        },
    ];
  }

  void movePaddle(double x) => sim.movePaddle(x);
  void serve() => sim.serve();

  void _shake(double amp, double t) {
    if (reduceMotion) return;
    _shakeAmp = amp;
    _shakeTime = t;
  }

  void _flash(double t) {
    if (!reduceMotion) _flashTime = t;
  }

  @override
  void update(double dt) {
    super.update(dt);
    final step = dt.clamp(0.0, 0.05);
    _clock += step;
    if (_shakeTime > 0) _shakeTime -= step;
    if (_flashTime > 0) _flashTime -= step;
    _updateParticles(step);
    if (_finishDelay > 0) {
      _finishDelay -= step;
      if (_finishDelay <= 0) _finish();
      return;
    }
    sim.step(step);
    _feedback();
    _spawnBreaks();
    if (sim.score != _lastScore || sim.bricksBroken != _lastBroken) {
      _lastScore = sim.score;
      _lastBroken = sim.bricksBroken;
      onScore(sim.score, config.isEndless ? 0 : 1 - sim.breakableLeft / sim.totalBreakable);
    }
    if (sim.cleared) {
      _flash(0.12);
      if (config.isEndless) {
        _stage++;
        sim
          ..score += 200 + sim.lives * 50
          ..lives = (sim.lives + 1).clamp(0, 5)
          ..load(BrickLevels.generate(BrickLevels.endlessStage(config.seed, _stage)));
        _bindLayout();
        onFeedback(Sfx.levelUp, Haptic.medium);
      } else {
        sim.score += sim.lives * 100;
        _finishDelay = 0.8;
      }
    } else if (sim.gameOver) {
      _finishDelay = 0.8;
    }
  }

  void _feedback() {
    if (sim.evLifeLost) {
      _shake(3, 0.3);
      _flash(0.1);
      onFeedback(Sfx.fail, Haptic.heavy);
    } else if (sim.evPower != null) {
      onFeedback(Sfx.star, Haptic.medium);
    } else if (sim.evBroken > 0) {
      _shake(1, 0.1);
      onFeedback(Sfx.pop, Haptic.light);
    } else if (sim.evHits > 0) {
      onFeedback(Sfx.bump, Haptic.light);
    } else if (sim.evPaddle > 0) {
      onFeedback(Sfx.tap, null);
    } else if (sim.evWall > 0) {
      onFeedback(Sfx.tick, null);
    }
  }

  void _spawnBreaks() {
    final bricks = sim.bricks;
    for (var i = 0; i < bricks.length; i++) {
      if (!_wasAlive[i] || bricks[i].alive) continue;
      _wasAlive[i] = false;
      final b = bricks[i];
      final col = b.spec.kind == BrickChars.steel
          ? P.grey
          : b.spec.kind == BrickChars.gold
          ? P.sand
          : int.parse(BrickSprites.colourHex[b.spec.kind]!, radix: 16);
      for (var k = 0; k < 6; k++) {
        final j = _nextParticle;
        _nextParticle = (_nextParticle + 1) % _maxParticles;
        _px[j] = b.left + 2 + k * 2;
        _py[j] = b.top + 3;
        _pvx[j] = (k - 2.5) * 18;
        _pvy[j] = -30 - (k % 3) * 15;
        _plife[j] = 0.45;
        _pcol[j] = col;
      }
    }
  }

  void _updateParticles(double dt) {
    for (var i = 0; i < _maxParticles; i++) {
      if (_plife[i] <= 0) continue;
      _plife[i] -= dt;
      _pvy[i] += 220 * dt;
      _px[i] += _pvx[i] * dt;
      _py[i] += _pvy[i] * dt;
    }
  }

  void _finish() {
    if (_done) return;
    _done = true;
    pauseEngine();
    onDone(
      BrickOutcome(
        completed: config.isEndless || sim.cleared,
        score: sim.score,
        lives: sim.lives,
        bricks: sim.bricksBroken,
      ),
    );
  }

  void _drawAt(Canvas canvas, ui.Image img, Rect src, double x, double y, Rect dst) {
    canvas
      ..save()
      ..translate(x.roundToDouble(), y.roundToDouble())
      ..drawImageRect(img, src, dst, _paint)
      ..restore();
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    canvas.save();
    if (_shakeTime > 0) {
      final f = (_clock * 60).floor();
      canvas.translate(((f * 7) % 3 - 1) * _shakeAmp, ((f * 13) % 3 - 1) * _shakeAmp);
    }
    _paint.color = pc(P.slate);
    for (var i = 0; i < _walls.length; i++) {
      canvas.drawRect(_walls[i], _paint);
    }
    _paint.color = const Color(0xFFFFFFFF);
    final bricks = sim.bricks;
    for (var i = 0; i < bricks.length; i++) {
      final b = bricks[i];
      if (b.alive) {
        final imgs = _brickImgs[i];
        canvas.drawImageRect(imgs[b.hp < 0 ? 0 : b.hp.clamp(0, imgs.length - 1)], _brickSrc, _brickDst[i], _paint);
      } else if (b.breakAnim > 0) {
        final frame = (b.breakAnim / 0.04).floor().clamp(0, 3);
        _paint.color = pc(P.white);
        canvas
          ..save()
          ..translate(b.left + 7, b.top + 3)
          ..drawRect(_breakFrames[frame], _paint)
          ..restore();
        _paint.color = const Color(0xFFFFFFFF);
      }
    }
    for (var i = 0; i < sim.powers.length; i++) {
      final p = sim.powers[i];
      if (p.active) _drawAt(canvas, _powerImgs[p.kind]!, _powerRect, p.x, p.y, _powerRect);
    }
    final wide = sim.wideTimer > 0;
    // Blink the wide paddle in its last two seconds.
    final showWide = wide && (sim.wideTimer > 2 || (_clock * 8).floor().isEven);
    _drawAt(
      canvas,
      showWide ? _wideImg : _paddleImg,
      showWide ? _wideSrc : _paddleSrc,
      sim.paddleX - (showWide ? BB.wideW : BB.paddleW) / 2,
      BB.paddleY,
      showWide ? _wideSrc : _paddleSrc,
    );
    for (var i = 0; i < sim.balls.length; i++) {
      final b = sim.balls[i];
      if (b.active) _drawAt(canvas, _ballImg, _ballRect, b.x, b.y, _ballRect);
    }
    for (var i = 0; i < _maxParticles; i++) {
      if (_plife[i] <= 0) continue;
      _paint.color = pc(_pcol[i]);
      canvas
        ..save()
        ..translate(_px[i].roundToDouble(), _py[i].roundToDouble())
        ..drawRect(_dot, _paint)
        ..restore();
    }
    _paint.color = const Color(0xFFFFFFFF);
    canvas.restore();
    for (var i = 0; i < sim.lives && i < 5; i++) {
      _drawAt(canvas, _heartImg, _heartRect, BB.width - 10 - i * 9, 5, _heartRect);
    }
    if (_flashTime > 0) {
      _flashPaint.color = pc(P.white).withAlpha(140);
      canvas.drawRect(_fullRect, _flashPaint);
    }
  }
}
