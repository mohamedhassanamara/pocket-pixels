import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Offset;

import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

/// Where the hero is and which picture shows it.
typedef GhostPose = ({double x, double y, int pose});

/// The best run of a time trial: every input, and where the hero was.
class GhostTape {
  GhostTape();

  /// Steps between two saved places.
  static const every = 4;

  final List<int> _places = [];
  final List<int> _inputs = [];
  int _last = -1;

  int steps = 0;

  /// Rounds [p] to what a tape can hold, so a replay runs the same.
  static StagePad rounded(StagePad p) => StagePad(
    x: (p.x * 64).round() / 64,
    y: (p.y * 64).round() / 64,
    held: p.held,
    pressed: p.pressed,
    drag: Offset((p.drag.dx * 8).round() / 8, (p.drag.dy * 8).round() / 8),
    taps: [for (final t in p.taps) Offset(t.dx.roundToDouble(), t.dy.roundToDouble())],
    touching: p.touching,
    thumbs: p.thumbs,
  );

  /// Notes one step: the input it got, and the place after it.
  void add(StagePad p, GhostPose at) {
    final row = [
      (p.x * 64).round(),
      (p.y * 64).round(),
      p.held | p.pressed << 4 | (p.touching ? 256 : 0) | (p.thumbs ? 512 : 0), //
      (p.drag.dx * 8).round(), (p.drag.dy * 8).round(), p.taps.length,
      for (final t in p.taps) ...[t.dx.round(), t.dy.round()],
    ];
    var same = _last >= 0 && _inputs.length == _last + 1 + row.length && _inputs[_last] < 32000;
    for (var i = 0; same && i < row.length; i++) {
      same = _inputs[_last + 1 + i] == row[i];
    }
    if (same) {
      _inputs[_last]++;
    } else {
      _last = _inputs.length;
      _inputs
        ..add(1)
        ..addAll(row);
    }
    if (steps % every == 0) _places.addAll([at.x.round(), at.y.round(), at.pose]);
    steps++;
  }

  /// The place at step [step], or null once the run is over.
  GhostPose? at(int step) {
    final i = step ~/ every * 3;
    if (step < 0 || i + 2 >= _places.length) return null;
    final j = i + 5 < _places.length ? i + 3 : i;
    final t = step % every / every;
    double mix(int k) => _places[i + k] + (_places[j + k] - _places[i + k]) * t;
    return (x: mix(0), y: mix(1), pose: _places[i + 2]);
  }

  /// Every input again, step by step.
  Iterable<StagePad> get replay sync* {
    for (var i = 0; i < _inputs.length;) {
      final taps = _inputs[i + 6];
      final bits = _inputs[i + 3];
      final pad = StagePad(
        x: _inputs[i + 1] / 64,
        y: _inputs[i + 2] / 64,
        held: bits & 15,
        pressed: bits >> 4 & 15,
        touching: bits & 256 != 0,
        thumbs: bits & 512 != 0,
        drag: Offset(_inputs[i + 4] / 8, _inputs[i + 5] / 8),
        taps: [
          for (var t = 0; t < taps; t++) Offset(_inputs[i + 7 + t * 2].toDouble(), _inputs[i + 8 + t * 2].toDouble()),
        ],
      );
      for (var n = 0; n < _inputs[i]; n++) {
        yield pad;
      }
      i += 7 + taps * 2;
    }
  }

  String encode() {
    String pack(List<int> v) =>
        base64Encode(Int16List.fromList([for (final n in v) n.clamp(-32768, 32767)]).buffer.asUint8List());
    return '$steps ${pack(_places)} ${pack(_inputs)}';
  }

  static GhostTape? tryDecode(String? text) {
    try {
      final parts = text!.split(' ');
      List<int> unpack(String s) => Int16List.view(Uint8List.fromList(base64Decode(s)).buffer).toList();
      return GhostTape()
        ..steps = int.parse(parts[0])
        .._places.addAll(unpack(parts[1]))
        .._inputs.addAll(unpack(parts[2]));
    } on Object {
      return null;
    }
  }
}
