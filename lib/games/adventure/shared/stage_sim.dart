import 'dart:ui' show Offset;

import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';

/// Steps per second of every campaign engine.
const int kStepsPerSecond = 60;
const double kStep = 1 / kStepsPerSecond;

/// Input for one step.
class StagePad {
  const StagePad({
    this.x = 0,
    this.y = 0,
    this.held = 0,
    this.pressed = 0,
    this.drag = Offset.zero,
    this.taps = const [],
    this.touching = false,
  });

  static const none = StagePad();

  /// -1, 0 or 1 per axis from the pad; a wheel gives values in between.
  final double x;
  final double y;

  /// Button bits: 1 is button A, 2 is B, 4 is C, 8 is D.
  final int held;

  /// Buttons that went down since the last step.
  final int pressed;

  /// Finger movement over the play area since the last step, in art pixels.
  final Offset drag;

  /// Taps in the play area since the last step.
  final List<Offset> taps;

  /// Whether a finger rests on the play area.
  final bool touching;

  bool get a => held & 1 != 0;
  bool get b => held & 2 != 0;
  bool get c => held & 4 != 0;
  bool get d => held & 8 != 0;
  bool get aDown => pressed & 1 != 0;
  bool get bDown => pressed & 2 != 0;
  bool get cDown => pressed & 4 != 0;
  bool get dDown => pressed & 8 != 0;
}

/// Something the view should make heard, felt or seen.
class Cue {
  const Cue(this.sfx, {this.haptic, this.shake = 0, this.freeze = 0})
    : x = 0,
      y = 0,
      color = -1,
      count = 0,
      text = null;

  /// A burst of [count] pixels at a place in the world.
  const Cue.puff(this.x, this.y, this.color, {this.count = 8, this.sfx, this.haptic, this.shake = 0, this.freeze = 0})
    : text = null;

  /// A short text rising from a place in the world.
  const Cue.text(this.x, this.y, String this.text, {this.color = 4})
    : sfx = null,
      haptic = null,
      shake = 0,
      freeze = 0,
      count = 0;

  final Sfx? sfx;
  final Haptic? haptic;

  /// Screen shake in art pixels.
  final double shake;

  /// Steps to stand still for (hit-stop).
  final int freeze;
  final double x;
  final double y;
  final int color;
  final int count;
  final String? text;
}

/// What a stage starts from.
class StageRun {
  StageRun(this.stage, {this.found = 0, Map<String, dynamic>? data}) : data = data ?? {};

  final StageSpec stage;

  /// Secrets found in earlier runs, one bit each.
  final int found;

  /// The campaign's own save data. Changes are kept when the stage is cleared.
  final Map<String, dynamic> data;
}

/// The rules of one stage: plain Dart, stepped 60 times a second, no drawing.
abstract class StageSim {
  StageSim(this.run);

  final StageRun run;
  StageSpec get stage => run.stage;

  int frame = 0;
  double get time => frame * kStep;

  /// Secrets picked up in this run, one bit each.
  int secrets = 0;

  /// Times the player was hurt.
  int hits = 0;

  /// Times the player went back to a checkpoint.
  int falls = 0;
  int score = 0;
  bool won = false;

  /// Only for stages that can be lost as a whole, such as a race.
  bool failed = false;
  final List<Cue> cues = [];

  int get hearts;
  int get maxHearts;

  /// Name and remaining strength (0..1) of the boss, once it is on screen.
  (String, double)? get boss => null;

  /// How far through the stage, 0..1.
  double get progress;

  /// Advances one step. Call [frame]++ through [advance] instead.
  void step(StagePad pad);

  void advance(StagePad pad) {
    if (won || failed) return;
    frame++;
    step(pad);
  }

  void cue(Sfx sfx, {Haptic? haptic, double shake = 0, int freeze = 0}) =>
      cues.add(Cue(sfx, haptic: haptic, shake: shake, freeze: freeze));

  void puff(double x, double y, int color, {int count = 8, Sfx? sfx, double shake = 0, int freeze = 0}) =>
      cues.add(Cue.puff(x, y, color, count: count, sfx: sfx, shake: shake, freeze: freeze));

  void say(double x, double y, String text, {int color = 4}) => cues.add(Cue.text(x, y, text, color: color));
}
