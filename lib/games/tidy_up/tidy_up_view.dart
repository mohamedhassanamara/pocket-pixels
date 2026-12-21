import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';
import 'package:pocket_pixels/games/tidy_up/tidy_up_logic.dart';
import 'package:pocket_pixels/games/tidy_up/tidy_up_painter.dart';

class TidyUpView extends StatefulWidget {
  const TidyUpView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<TidyUpView> createState() => _TidyUpViewState();
}

class _TidyUpViewState extends GameLoopState<TidyUpView> {
  late final TidyLogic logic = TidyLogic(TidyUpGenerator.generate(widget.config));
  late final TidyLayout layout = TidyLayout(logic.level);
  late final Map<int, Offset> pos = {for (final i in logic.level.items) i.id: layout.home(i)};
  final Map<int, Offset> _target = {};
  final Map<int, double> _snapFx = {};
  late final List<int> order = [for (final i in logic.level.items) i.id];
  int? _drag;
  Offset _grab = Offset.zero;
  double _finishIn = -1;

  @override
  void initState() {
    super.initState();
    startLoop();
  }

  @override
  void tick(double dt) {
    var dirty = _target.isNotEmpty || _snapFx.isNotEmpty;
    final k = math.min(1, dt * 18).toDouble();
    for (final id in _target.keys.toList()) {
      final p = pos[id]!;
      final t = _target[id]!;
      final next = Offset.lerp(p, t, k)!;
      if ((next - t).distance < 0.6) {
        pos[id] = t;
        _target.remove(id);
      } else {
        pos[id] = next;
      }
    }
    _snapFx.updateAll((_, v) => v - dt);
    _snapFx.removeWhere((_, v) => v <= 0);
    if (_finishIn > 0) {
      _finishIn -= dt;
      if (_finishIn <= 0) {
        _finish();
        dirty = false;
      }
    }
    if (dirty) setState(() {});
  }

  void _finish() {
    stopLoop();
    final n = logic.level.items.length;
    widget.onFinish(
      LevelResult(
        completed: true,
        stars: TidyUpGenerator.stars(logic.misdrops, n),
        score: TidyUpGenerator.score(logic.misdrops, n),
        time: scope.elapsed,
        stats: {'misdrops': logic.misdrops, 'items': n},
      ),
    );
  }

  TidyItem _item(int id) => logic.level.items[id];

  /// Exact hits first, then a small slop so single-cell items meet 44 dp.
  void _start(Offset p) {
    if (_finishIn > 0 || _grabAt(p)) return;
    for (final slop in const [Offset(-3, 0), Offset(3, 0), Offset(0, -3), Offset(0, 3)]) {
      if (_grabAt(p + slop)) return;
    }
  }

  bool _grabAt(Offset p) {
    for (final id in order.reversed) {
      if (logic.isPlaced(id)) continue;
      final item = _item(id);
      final o = pos[id]!;
      final c = ((p.dx - o.dx) / TidyLayout.cell).floor();
      final r = ((p.dy - o.dy) / TidyLayout.cell).floor();
      if (item.shape.has(c, r)) {
        _drag = id;
        _grab = p - o;
        _target.remove(id);
        order
          ..remove(id)
          ..add(id);
        scope.sfx(Sfx.tap);
        setState(() {});
        return true;
      }
    }
    return false;
  }

  void _move(Offset p) {
    final id = _drag;
    if (id == null) return;
    final item = _item(id);
    final o = p - _grab;
    pos[id] = Offset(
      o.dx.clamp(0, kGameSize.width - item.shape.width * TidyLayout.cell).roundToDouble(),
      o.dy.clamp(0, kGameSize.height - item.shape.height * TidyLayout.cell).roundToDouble(),
    );
    setState(() {});
  }

  void _end() {
    final id = _drag;
    _drag = null;
    if (id == null) return;
    final item = _item(id);
    final p = pos[id]!;
    final near = layout.nearestFreeSlot(logic, p);
    if (near != null && near.fits(item)) {
      logic.drop(item, near);
      _target[id] = layout.slotPos(near);
      if (!scope.reduceMotion) _snapFx[id] = 0.25;
      scope
        ..sfx(chimes[logic.placed.length % chimes.length])
        ..haptic(Haptic.light);
      scope.progress.value = logic.progress;
      if (logic.done) _finishIn = 0.9;
    } else if (near != null || layout.overShelf(p, item.shape)) {
      logic.drop(item, near);
      _target[id] = layout.home(item);
      scope
        ..sfx(Sfx.bump)
        ..haptic(Haptic.select);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: (d) => _start(d.localPosition),
      onPanUpdate: (d) => _move(d.localPosition),
      onPanEnd: (_) => _end(),
      onPanCancel: _end,
      child: CustomPaint(
        size: kGameSize,
        painter: TidyPainter(
          logic: logic,
          layout: layout,
          pos: Map.of(pos),
          order: List.of(order),
          snapFx: Map.of(_snapFx),
          dragging: _drag,
        ),
      ),
    );
  }
}
