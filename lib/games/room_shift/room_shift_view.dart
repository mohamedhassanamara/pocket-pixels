import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/room_shift/room_shift_logic.dart';
import 'package:pocket_pixels/games/room_shift/room_shift_sprites.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';

class RoomShiftView extends StatefulWidget {
  const RoomShiftView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<RoomShiftView> createState() => _RoomShiftViewState();
}

class _RoomShiftViewState extends GameLoopState<RoomShiftView> {
  late final RoomShiftLogic logic = RoomShiftLogic(RoomShiftGenerator.generate(widget.config));
  int _barWidth = -1;

  @override
  void initState() {
    super.initState();
    startLoop();
  }

  int get _bar => logic.phase == RoomPhase.look || logic.phase == RoomPhase.answer
      ? ((1 - logic.phaseTime / logic.phaseLength) * RoomLayout.width).ceil().clamp(0, RoomLayout.width)
      : 0;

  @override
  void tick(double dt) {
    final changed = logic.update(dt);
    if (changed) {
      switch (logic.phase) {
        case RoomPhase.dark:
          scope.sfx(Sfx.whoosh);
        case RoomPhase.answer:
          scope.sfx(Sfx.tick);
        case RoomPhase.reveal: // time ran out
          scope.sfx(Sfx.fail);
        case RoomPhase.look:
          scope.sfx(Sfx.tap);
        case RoomPhase.done:
          _finish();
          return;
      }
      scope.progress.value = logic.progress;
    }
    // Repaint only when the bar loses a pixel or something else moved.
    if (changed || _bar != _barWidth || shakeOffset != Offset.zero) {
      _barWidth = _bar;
      setState(() {});
    }
  }

  void _finish() {
    stopLoop();
    final level = logic.level;
    final stars = RoomShiftLogic.stars(
      found: logic.foundTotal,
      total: level.totalChanges,
      mistakes: logic.mistakes,
      rounds: level.rounds.length,
      slips: widget.config.difficulty < 0.5 ? 1 : 0,
    );
    widget.onFinish(
      LevelResult(
        completed: stars > 0,
        stars: stars,
        score: RoomShiftLogic.score(found: logic.foundTotal, mistakes: logic.mistakes),
        time: scope.elapsed,
        stats: {'found': logic.foundTotal, 'mistakes': logic.mistakes},
      ),
    );
  }

  void _tap(Offset p) {
    if (scope.paused.value) return;
    final place = RoomLayout.hit(p);
    if (place == null) return;
    switch (logic.tap(place)) {
      case RoomTap.ignored:
        return;
      case RoomTap.found:
        scope
          ..sfx(Sfx.select)
          ..haptic(Haptic.light);
      case RoomTap.wrong:
        scope
          ..sfx(Sfx.bump)
          ..haptic(Haptic.medium);
        shake(1, 0.15);
      case RoomTap.roundOver:
        scope
          ..sfx(Sfx.success)
          ..haptic(Haptic.medium);
    }
    scope.progress.value = logic.progress;
    setState(() {});
  }

  String get _title => switch (logic.phase) {
    RoomPhase.look => 'REMEMBER THE ROOM',
    RoomPhase.dark => 'LIGHTS OUT...',
    RoomPhase.answer => 'TAP WHAT CHANGED',
    _ => logic.foundHere == logic.found.length ? 'ALL FOUND!' : 'THESE CHANGED',
  };

  @override
  Widget build(BuildContext context) {
    final answering = logic.showsAfter;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (d) => _tap(d.localPosition),
      child: Stack(
        children: [
          CustomPaint(size: kGameSize, painter: _RoomPainter(logic, _bar, shakeOffset)),
          Positioned(
            left: 0,
            right: 0,
            top: 16,
            child: Column(
              children: [
                PixelText('ROOM ${logic.roundIndex + 1}/${logic.level.rounds.length}', color: pc(P.grey)),
                const SizedBox(height: 4),
                PixelText(_title),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: RoomLayout.bottom + 10.0,
            child: Column(
              children: [
                PixelText(
                  answering
                      ? 'FOUND ${logic.foundHere}/${logic.found.length}'
                      : '${logic.found.length} CHANGE${logic.found.length == 1 ? '' : 'S'} TO COME',
                  color: pc(answering ? P.white : P.grey),
                ),
                const SizedBox(height: 6),
                PixelText(
                  answering ? 'MISSES ${logic.wrongPlaces.length}/${RoomShiftLogic.maxWrong}' : '',
                  color: pc(logic.wrongPlaces.isEmpty ? P.grey : P.orange),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Fixed geometry of the room in game pixels.
abstract final class RoomLayout {
  static const left = 5;
  static const top = 56;
  static const width = 170;
  static const placeWidth = 34;
  static const wallHeight = 34;
  static const floorHeight = 40;
  static const int floorTop = top + kWallRows * wallHeight + 6;
  static const int bottom = floorTop + kFloorRows * floorHeight;

  static Rect place(int i) {
    final x = (left + (i % kRoomCols) * placeWidth).toDouble();
    final row = i ~/ kRoomCols;
    return row < kWallRows
        ? Rect.fromLTWH(x, (top + row * wallHeight).toDouble(), placeWidth.toDouble(), wallHeight.toDouble())
        : Rect.fromLTWH(
            x,
            (floorTop + (row - kWallRows) * floorHeight).toDouble(),
            placeWidth.toDouble(),
            floorHeight.toDouble(),
          );
  }

  static int? hit(Offset p) {
    for (var i = 0; i < kPlaces; i++) {
      if (place(i).contains(p)) return i;
    }
    return null;
  }
}

class _RoomPainter extends CustomPainter {
  _RoomPainter(this.logic, this.bar, this.shake);

  final RoomShiftLogic logic;
  final int bar;
  final Offset shake;

  static const List<int> _wallColors = [P.lilac, P.teal, P.pink, P.slate, P.blue];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(shake.dx, shake.dy);
    final paint = pixelPaint();
    const left = RoomLayout.left + 0.0;
    const top = RoomLayout.top + 0.0;
    const width = RoomLayout.width + 0.0;
    if (bar > 0) {
      paint.color = pc(logic.phase == RoomPhase.look ? P.yellow : P.lilac);
      canvas.drawRect(Rect.fromLTWH(left, top - 7, bar.toDouble(), 3), paint);
    }
    const frame = Rect.fromLTRB(left - 1, top - 1, left + width + 1, RoomLayout.bottom + 1.0);
    if (logic.phase == RoomPhase.dark) {
      paint.color = pc(P.navy);
      canvas.drawRect(frame, paint);
      strokeRectPx(canvas, frame, paint..color = pc(P.slate));
      return;
    }
    // Wall with thin stripes, skirting board, then a plank floor.
    const floorTop = RoomLayout.floorTop + 0.0;
    paint.color = pc(P.slate);
    canvas.drawRect(const Rect.fromLTRB(left, top, left + width, floorTop), paint);
    paint.color = pc(_wallColors[logic.roundIndex % _wallColors.length]);
    for (var x = 8.0; x < width; x += 17) {
      canvas.drawRect(Rect.fromLTWH(left + x, top, 1, floorTop - top), paint);
    }
    paint.color = pc(P.white);
    canvas.drawRect(const Rect.fromLTWH(left, floorTop - 5, width, 4), paint);
    paint.color = pc(P.brown);
    canvas.drawRect(const Rect.fromLTRB(left, floorTop, left + width, RoomLayout.bottom + 0.0), paint);
    paint.color = pc(P.ink);
    for (var y = floorTop - 1; y < RoomLayout.bottom; y += 10) {
      canvas.drawRect(Rect.fromLTWH(left, y, width, 1), paint);
      final shift = ((y - floorTop) ~/ 10).isEven ? 20.0 : 58.0;
      for (var x = shift; x < width; x += 76) {
        canvas.drawRect(Rect.fromLTWH(left + x, y, 1, math.min(10, RoomLayout.bottom - y)), paint);
      }
    }
    strokeRectPx(canvas, frame, paint..color = pc(P.grey));

    final room = logic.showsAfter ? logic.round.after : logic.round.before;
    for (var i = 0; i < kPlaces; i++) {
      if (room[i] >= 0) _thing(canvas, RoomSprites.all[room[i]], i);
    }
    if (logic.showsAfter) _paintMarks(canvas, paint);
  }

  void _paintMarks(Canvas canvas, Paint paint) {
    for (final (c, change) in logic.round.changes.indexed) {
      final isFound = logic.found[c];
      if (!isFound && logic.phase == RoomPhase.answer) continue;
      for (final place in change.places) {
        // An empty place shows the shadow of what used to be there.
        if (logic.round.after[place] < 0) {
          final at = _origin(place);
          drawTinted(canvas, RoomSprites.shadows[logic.round.before[place]], at.dx, at.dy, pc(P.ink), scale: 2);
        }
        paint.color = pc(isFound ? P.green : P.yellow);
        final r = RoomLayout.place(place).deflate(1);
        strokeRectPx(canvas, r, paint);
        strokeRectPx(canvas, r.deflate(1), paint);
      }
    }
    paint.color = pc(P.red);
    for (final place in logic.wrongPlaces) {
      final c = RoomLayout.place(place).center;
      for (var i = -5.0; i < 5; i++) {
        canvas
          ..drawRect(Rect.fromLTWH(c.dx + i, c.dy + i, 2, 2), paint)
          ..drawRect(Rect.fromLTWH(c.dx + i, c.dy - i, 2, 2), paint);
      }
    }
  }

  static Offset _origin(int place) {
    final r = RoomLayout.place(place);
    return Offset(r.left + 3, r.bottom - (place < kWallPlaces ? 31 : 32));
  }

  static void _thing(Canvas canvas, Sprite sprite, int place) {
    final at = _origin(place);
    SpriteAtlas.instance.draw(canvas, sprite, at.dx, at.dy, scale: 2);
  }

  @override
  bool shouldRepaint(_RoomPainter old) => true;
}
