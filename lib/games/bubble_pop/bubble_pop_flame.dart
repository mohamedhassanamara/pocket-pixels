import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:pocket_pixels/core/pixel/palette.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/games/bubble_pop/bubble_pop_logic.dart';
import 'package:pocket_pixels/games/bubble_pop/bubble_pop_sprites.dart';

/// Flame renderer for [BubbleField]. Everything drawn per frame is
/// preallocated in [onLoad]; [update] and [render] do not allocate.
class BubblePopFlame extends Game {
  BubblePopFlame({
    required this.field,
    required this.pausedListenable,
    required this.showGlyphs,
    required this.reduceMotion,
    required this.onDone,
  });

  final BubbleField field;
  final ValueListenable<bool> pausedListenable;
  final bool showGlyphs;
  final bool reduceMotion;
  final VoidCallback onDone;

  bool _finished = false;
  double _finishIn = -1;

  late final ui.Image _backdrop;
  late final ui.Image _big;
  late final ui.Image _small;
  late final ui.Image _burst;
  final Map<int, ui.Paint> _tints = {};
  final Map<int, ui.Image> _glyphImages = {};
  late final ui.Paint _glyphPaint;
  final ui.Paint _plain = ui.Paint()
    ..isAntiAlias = false
    ..filterQuality = ui.FilterQuality.none;

  @override
  Future<void> onLoad() async {
    final atlas = SpriteAtlas.instance;
    _backdrop = _renderBackdrop();
    _big = atlas.image(bubbleBig);
    _small = atlas.image(bubbleSmall);
    _burst = atlas.image(bubbleBurst);
    for (final c in kBubbleColors) {
      _tints[c] = ui.Paint()
        ..isAntiAlias = false
        ..filterQuality = ui.FilterQuality.none
        ..colorFilter = ui.ColorFilter.mode(pc(c), ui.BlendMode.srcIn);
    }
    for (final g in kBubbleGlyphs) {
      _glyphImages[g] = atlas.image(Symbols.masks[g]);
    }
    _glyphPaint = ui.Paint()
      ..isAntiAlias = false
      ..filterQuality = ui.FilterQuality.none
      ..colorFilter = ui.ColorFilter.mode(pc(P.navy), ui.BlendMode.srcIn);
  }

  @override
  void onMount() {
    super.onMount();
    pausedListenable.addListener(_syncPause);
    _syncPause();
  }

  @override
  void onRemove() {
    pausedListenable.removeListener(_syncPause);
    super.onRemove();
  }

  void _syncPause() => pausedListenable.value ? pauseEngine() : resumeEngine();

  @override
  ui.Color backgroundColor() => pc(P.ink);

  @override
  void update(double dt) {
    if (_finished) return;
    field.update(dt.clamp(0, 0.05));
    if (field.done && _finishIn < 0) _finishIn = 0.8;
    if (_finishIn > 0) {
      _finishIn -= dt;
      if (_finishIn <= 0) {
        _finished = true;
        onDone();
      }
    }
  }

  @override
  void render(ui.Canvas canvas) {
    canvas.drawImage(_backdrop, ui.Offset.zero, _plain);
    for (final b in field.pool) {
      if (b.state == Bubble.free) continue;
      final left = (b.x - b.radius).roundToDouble();
      final top = (b.y - b.radius).roundToDouble();
      canvas
        ..save()
        ..translate(left, top);
      final tint = _tints[b.color] ?? _plain;
      if (b.state == Bubble.popping) {
        if (!reduceMotion) {
          final s = (b.size - 16) / 2;
          canvas
            ..translate(s, s)
            ..drawImage(_burst, ui.Offset.zero, tint);
        }
      } else {
        canvas.drawImage(b.size >= 16 ? _big : _small, ui.Offset.zero, tint);
        if (showGlyphs) {
          final g = _glyphImages[b.glyph];
          if (g != null) {
            final o = ((b.size - 8) / 2).floorToDouble();
            canvas
              ..translate(o, o)
              ..drawImage(g, ui.Offset.zero, _glyphPaint);
          }
        }
      }
      canvas.restore();
    }
  }

  ui.Image _renderBackdrop() {
    final recorder = ui.PictureRecorder();
    final c = ui.Canvas(recorder);
    final p = ui.Paint()..isAntiAlias = false;
    p.color = pc(P.ink);
    c.drawRect(const ui.Rect.fromLTWH(0, 0, kFieldWidth, kFieldHeight), p);
    p.color = pc(P.slate);
    // Faint drifting-water dashes.
    for (var i = 0; i < 26; i++) {
      final x = (i * 53) % 172 + 4.0;
      final y = (i * 97) % 280 + 8.0;
      c.drawRect(ui.Rect.fromLTWH(x, y, 3, 1), p);
    }
    p.color = pc(P.sand);
    c.drawRect(const ui.Rect.fromLTWH(0, kFieldBottom + 8, kFieldWidth, kFieldHeight - kFieldBottom - 8), p);
    p.color = pc(P.brown);
    for (var x = 2; x < kFieldWidth; x += 9) {
      c.drawRect(ui.Rect.fromLTWH(x.toDouble(), kFieldBottom + 12 + (x % 3) * 2, 2, 1), p);
    }
    p.color = pc(P.forest);
    for (final x in [14.0, 60.0, 122.0, 160.0]) {
      for (var h = 0; h < 14; h += 2) {
        c.drawRect(ui.Rect.fromLTWH(x + (h % 4 == 0 ? 0 : 1), kFieldBottom + 6 - h, 1, 2), p);
      }
    }
    final pic = recorder.endRecording();
    final img = pic.toImageSync(kFieldWidth.toInt(), kFieldHeight.toInt());
    pic.dispose();
    return img;
  }
}
