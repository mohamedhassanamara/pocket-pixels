import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';

/// One picture in a scene, placed by its bottom centre.
class ArtPiece {
  const ArtPiece(this.sprite, this.x, this.y, {this.scale = 1, this.bob = 0});

  final Sprite sprite;
  final double x;
  final double y;
  final double scale;

  /// Pixels it hops up and down.
  final double bob;
}

/// A small picture described as data: sky, ground and sprites.
class SceneArt {
  const SceneArt({
    required this.sky,
    required this.ground,
    required this.horizon,
    this.glow,
    this.stars = false,
    this.pieces = const [],
  });

  /// Palette indices.
  final int sky;
  final int ground;

  /// Colour of a band just above the horizon.
  final int? glow;

  /// Height of the horizon, 0..1.
  final double horizon;
  final bool stars;
  final List<ArtPiece> pieces;

  SceneArt plus(List<ArtPiece> more) =>
      SceneArt(sky: sky, ground: ground, horizon: horizon, glow: glow, stars: stars, pieces: [...pieces, ...more]);

  void paint(Canvas canvas, Size size, {double time = 0, bool still = true}) {
    final p = pixelPaint(pc(sky));
    canvas
      ..save()
      ..clipRect(Offset.zero & size, doAntiAlias: false)
      ..drawRect(Offset.zero & size, p);
    final h = (size.height * horizon).roundToDouble();
    if (stars) {
      final rng = SeededRng(sky * 31 + ground);
      for (var i = 0; i < size.width / 6; i++) {
        p.color = pc(i % 4 == 0 ? P.white : P.grey);
        canvas.drawRect(Rect.fromLTWH(rng.nextInt(size.width.toInt()) + 0.0, rng.nextInt(h.toInt()) + 0.0, 1, 1), p);
      }
    }
    if (glow != null) {
      for (var i = 0; i < 3; i++) {
        p.color = Color.lerp(pc(sky), pc(glow!), 0.25 * (i + 1))!;
        final band = (h * 0.16).roundToDouble();
        canvas.drawRect(Rect.fromLTWH(0, h - band * (3 - i), size.width, band), p);
      }
    }
    p.color = pc(ground);
    canvas.drawRect(Rect.fromLTWH(0, h, size.width, size.height - h), p);
    p.color = Color.lerp(pc(ground), pc(P.navy), 0.25)!;
    for (var x = 0.0; x < size.width; x += 9) {
      canvas.drawRect(Rect.fromLTWH(x + (x ~/ 9 % 3), h + 3 + (x ~/ 9 * 7) % 9, 4, 1), p);
    }
    for (final (i, a) in pieces.indexed) {
      final hop = a.bob == 0 || still ? 0.0 : ((time * 2.4 + i * 0.7).floor().isEven ? 0.0 : -a.bob);
      final w = a.sprite.spriteWidth * a.scale;
      SpriteAtlas.instance.draw(
        canvas,
        a.sprite,
        (a.x - w / 2).roundToDouble(),
        (a.y - a.sprite.spriteHeight * a.scale + hop).roundToDouble(),
        scale: a.scale,
      );
    }
    canvas.restore();
  }
}

/// Something said. An empty [who] is the storyteller.
class Line {
  const Line(this.who, this.text);

  final String who;
  final String text;

  /// Longest text that fits the box.
  static const maxLength = 96;
}

class Scene {
  const Scene(this.art, this.lines);

  final SceneArt art;
  final List<Line> lines;
}

/// Plays scenes: tap to finish a line or go on, SKIP to leave.
class ScenePlayer extends StatefulWidget {
  const ScenePlayer({required this.scenes, required this.onDone, super.key, this.still = false, this.onLine});

  final List<Scene> scenes;
  final VoidCallback onDone;
  final bool still;
  final VoidCallback? onLine;

  static const artSize = Size(180, 190);

  @override
  State<ScenePlayer> createState() => ScenePlayerState();
}

@visibleForTesting
class ScenePlayerState extends State<ScenePlayer> with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(vsync: this, duration: const Duration(minutes: 10));
  int _scene = 0;
  int _line = 0;
  Duration _since = Duration.zero;
  bool _whole = false;

  @override
  void initState() {
    super.initState();
    _whole = widget.still;
    _clock.forward();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  Duration get _now => _clock.lastElapsedDuration ?? Duration.zero;
  Line get _current => widget.scenes[_scene].lines[_line];
  int get _shown => _whole ? _current.text.length : ((_now - _since).inMilliseconds / 24).floor();

  void _next() {
    if (_shown < _current.text.length) {
      setState(() => _whole = true);
      return;
    }
    widget.onLine?.call();
    if (_line + 1 < widget.scenes[_scene].lines.length) {
      _line++;
    } else if (_scene + 1 < widget.scenes.length) {
      _scene++;
      _line = 0;
    } else {
      widget.onDone();
      return;
    }
    setState(() {
      _since = _now;
      _whole = widget.still;
    });
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: _next,
    child: ColoredBox(
      color: pc(P.navy),
      child: AnimatedBuilder(
        animation: _clock,
        builder: (context, _) {
          final line = _current;
          final n = _shown.clamp(0, line.text.length);
          return Stack(
            children: [
              CustomPaint(
                size: ScenePlayer.artSize,
                painter: SceneArtPainter(
                  widget.scenes[_scene].art,
                  time: _now.inMilliseconds / 1000,
                  still: widget.still,
                ),
              ),
              Positioned(
                left: 4,
                right: 4,
                top: 196,
                height: 96,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(8, 8, 6, 4),
                  decoration: BoxDecoration(
                    color: pc(P.ink),
                    border: Border.all(color: pc(P.grey), width: 2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (line.who.isNotEmpty) ...[
                        PixelText(line.who.toUpperCase(), color: pc(P.yellow)),
                        const SizedBox(height: 2),
                      ],
                      PixelText(line.text.substring(0, n), size: 7, height: 1.7),
                    ],
                  ),
                ),
              ),
              Positioned(left: 8, top: 298, child: PixelText('Tap to go on', size: 7, color: pc(P.slate))),
              Positioned(
                right: 2,
                top: 294,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onDone,
                  child: Container(
                    width: 48,
                    height: 24,
                    alignment: Alignment.center,
                    child: PixelText('SKIP', color: pc(P.grey)),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class SceneArtPainter extends CustomPainter {
  const SceneArtPainter(this.art, {this.time = 0, this.still = true});

  final SceneArt art;
  final double time;
  final bool still;

  @override
  void paint(Canvas canvas, Size size) => art.paint(canvas, size, time: time, still: still);

  @override
  bool shouldRepaint(SceneArtPainter old) => old.time != time || !identical(old.art, art);
}

/// Rolling names, then THE END.
class CreditsRoll extends StatefulWidget {
  const CreditsRoll({required this.title, required this.lines, required this.onDone, super.key, this.still = false});

  final String title;
  final List<String> lines;
  final VoidCallback onDone;
  final bool still;

  @override
  State<CreditsRoll> createState() => _CreditsRollState();
}

class _CreditsRollState extends State<CreditsRoll> with SingleTickerProviderStateMixin {
  late final double _length = widget.lines.length * 16.0 + 320;
  late final AnimationController _roll = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (_length * 28).round()),
  )..addStatusListener((s) => setState(() {}));

  @override
  void initState() {
    super.initState();
    if (widget.still) {
      _roll.value = 1;
    } else {
      _roll.forward();
    }
  }

  @override
  void dispose() {
    _roll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => _roll.isCompleted ? widget.onDone() : _roll.value = 1,
    child: ColoredBox(
      color: pc(P.navy),
      child: SizedBox(
        width: 180,
        height: 320,
        child: _roll.isCompleted
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  PixelText('THE END', size: 20, color: pc(P.yellow)),
                  const SizedBox(height: 16),
                  PixelText(widget.title.toUpperCase(), color: pc(P.sand)),
                  const SizedBox(height: 28),
                  const PixelText('Something new', size: 7),
                  const PixelText('waits on the map.', size: 7),
                  const SizedBox(height: 28),
                  PixelText('Tap to go on', size: 7, color: pc(P.grey)),
                ],
              )
            : ClipRect(
                child: AnimatedBuilder(
                  animation: _roll,
                  builder: (context, _) => Stack(
                    children: [
                      for (final (i, l) in widget.lines.indexed)
                        Positioned(
                          left: 4,
                          right: 4,
                          top: (320 + i * 16 - _roll.value * _length).roundToDouble(),
                          child: PixelText(
                            l,
                            size: 7,
                            align: TextAlign.center,
                            color: pc(l == l.toUpperCase() ? P.yellow : P.white),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
      ),
    ),
  );
}
