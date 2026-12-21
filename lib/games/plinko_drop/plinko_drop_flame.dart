import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/tiny_digits.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/plinko_drop/plinko_drop_logic.dart';

/// The peg board. It replays a drawn [PlinkoDrop]; it never decides anything.
class PlinkoFlame extends FlameGame {
  PlinkoFlame({required this.chip, required this.onPeg, required this.onLanded, required this.reduceMotion});

  final Sprite chip;
  final void Function(int row) onPeg;
  final VoidCallback onLanded;
  final bool reduceMotion;

  static const _peg = Rect.fromLTWH(-1, -1, 3, 3);
  static const _chipDst = Rect.fromLTWH(-6, -6, 12, 12);
  static const _chipSrc = Rect.fromLTWH(0, 0, 12, 12);
  static const _trail = 5;
  static const _dot = Rect.fromLTWH(-1, -1, 2, 2);

  final PlinkoMotion motion = PlinkoMotion();
  final Paint _paint = pixelPaint();
  final Float64List _lit = Float64List(Board.rows);
  final Int32List _litPeg = Int32List(Board.rows);
  final Float64List _tx = Float64List(_trail);
  final Float64List _ty = Float64List(_trail);
  double _trailTime = 0;
  double _landedTime = 0;

  late ui.Image _chipImage;
  ui.Picture? _board;
  PlinkoRisk _risk = PlinkoRisk.low;

  /// The slot the chip rests in, or -1.
  int landed = -1;

  PlinkoRisk get risk => _risk;
  set risk(PlinkoRisk r) {
    _risk = r;
    _rebuild();
  }

  @override
  Color backgroundColor() => pc(P.navy);

  @override
  Future<void> onLoad() async {
    _chipImage = SpriteAtlas.instance.image(chip);
    _rebuild();
  }

  void drop(PlinkoDrop d, SeededRng look) {
    landed = -1;
    _trailTime = 0;
    _tx.fillRange(0, _trail, Board.centerX);
    _ty.fillRange(0, _trail, Board.startY);
    motion.start(d, look);
  }

  @override
  void onRemove() {
    _board?.dispose();
    _board = null;
    super.onRemove();
  }

  static int _slotColor(int fifths) {
    if (fifths >= 60) return P.yellow;
    if (fifths >= 15) return P.orange;
    if (fifths > 5) return P.green;
    return fifths >= 4 ? P.grey : P.slate;
  }

  /// Records everything that stands still, so a frame is one picture + chip.
  void _rebuild() {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final p = pixelPaint(pc(P.ink));
    // Stepped triangle behind the pegs.
    for (var r = 0; r < Board.rows; r++) {
      final half = (r + 2) * Board.spacing / 2;
      canvas.drawRect(Rect.fromLTRB(90 - half, Board.pegY(r) - 10, 90 + half, Board.pegY(r) + 10), p);
    }
    canvas.drawRect(const Rect.fromLTWH(0, 174, Board.width, 16), p);
    for (var s = 0; s <= Board.slots; s++) {
      p.color = pc(P.lilac);
      final x = (s * Board.spacing - 1).clamp(0.0, Board.width - 2);
      canvas.drawRect(Rect.fromLTWH(x, 174, 2, 18), p);
    }
    for (var r = 0; r < Board.rows; r++) {
      for (var k = 0; k <= r; k++) {
        final x = Board.pegX(r, k);
        p.color = pc(P.slate);
        canvas.drawRect(Rect.fromLTWH(x - 1, Board.pegY(r) + 2, 3, 1), p);
        p.color = pc(P.lilac);
        canvas.drawRect(_peg.translate(x, Board.pegY(r)), p);
        p.color = pc(P.white);
        canvas.drawRect(Rect.fromLTWH(x - 1, Board.pegY(r) - 1, 1, 1), p);
      }
    }
    for (var s = 0; s < Board.slots; s++) {
      final c = _slotColor(_risk.fifths[s]);
      p.color = pc(c);
      canvas.drawRect(Rect.fromLTWH(s * Board.spacing + 1, 191, Board.spacing - 2, 11), p);
      TinyDigits.draw(canvas, _risk.multiplier(s), Board.slotX(s), 194, pc(c == P.slate ? P.white : P.navy));
    }
    _board?.dispose();
    _board = recorder.endRecording();
  }

  @override
  void update(double dt) {
    super.update(dt);
    final step = dt > 0.05 ? 0.05 : dt;
    for (var r = 0; r < Board.rows; r++) {
      if (_lit[r] > 0) _lit[r] -= step;
    }
    if (_landedTime > 0) _landedTime -= step;
    if (!motion.active) return;
    _trailTime += step;
    if (_trailTime > 0.03) {
      _trailTime = 0;
      for (var i = _trail - 1; i > 0; i--) {
        _tx[i] = _tx[i - 1];
        _ty[i] = _ty[i - 1];
      }
      _tx[0] = motion.x;
      _ty[0] = motion.y;
    }
    motion.step(step);
    final row = motion.hitRow;
    if (row >= 0) {
      _lit[row] = 0.25;
      _litPeg[row] = motion.hitPeg;
      onPeg(row);
    }
    if (motion.resting) {
      landed = motion.slotAtX;
      _landedTime = 0.6;
      onLanded();
    }
  }

  void _rectAt(Canvas canvas, double x, double y, Rect r, int color) {
    _paint.color = pc(color);
    canvas
      ..save()
      ..translate(x.roundToDouble(), y.roundToDouble())
      ..drawRect(r, _paint)
      ..restore();
  }

  static const _markTop = Rect.fromLTWH(-9, 0, 18, 1);
  static const _markSide = Rect.fromLTWH(-9, 0, 1, 11);
  static const _markSideR = Rect.fromLTWH(8, 0, 1, 11);

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final board = _board;
    if (board == null) return;
    canvas.drawPicture(board);
    for (var r = 0; r < Board.rows; r++) {
      if (_lit[r] > 0) _rectAt(canvas, Board.pegX(r, _litPeg[r]), Board.pegY(r), _peg, P.yellow);
    }
    if (landed >= 0 && (reduceMotion || _landedTime <= 0 || (_landedTime * 10).floor().isEven)) {
      final x = Board.slotX(landed);
      _rectAt(canvas, x, 191, _markTop, P.white);
      _rectAt(canvas, x, 201, _markTop, P.white);
      _rectAt(canvas, x, 191, _markSide, P.white);
      _rectAt(canvas, x, 191, _markSideR, P.white);
    }
    if (motion.active && !reduceMotion) {
      for (var i = 1; i < _trail; i++) {
        _rectAt(canvas, _tx[i], _ty[i], _dot, i < 3 ? P.grey : P.slate);
      }
    }
    _paint.color = const Color(0xFFFFFFFF);
    canvas
      ..save()
      ..translate(motion.x.roundToDouble(), motion.y.roundToDouble())
      ..drawImageRect(_chipImage, _chipSrc, _chipDst, _paint)
      ..restore();
  }
}
