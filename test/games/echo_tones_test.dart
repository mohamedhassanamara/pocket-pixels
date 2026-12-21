import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/echo_tones/echo_tones_game.dart';
import 'package:pocket_pixels/games/echo_tones/echo_tones_logic.dart';
import 'package:pocket_pixels/games/game_contract.dart';

import '../helpers/game_harness.dart';

/// Runs the logic until it waits for input.
void _toInput(EchoLogic l) {
  for (var i = 0; i < 2000 && l.phase != EchoPhase.input && !l.finished; i++) {
    l.tick(0.02);
  }
}

void main() {
  test('levels are valid and get harder', () {
    var lastTarget = 0;
    var lastOn = 1.0;
    for (var lvl = 0; lvl < 30; lvl++) {
      final level = EchoGenerator.generate(LevelConfig.forLevel('echo_tones', lvl));
      expect(level.sequence.every((p) => p >= 0 && p < 4), isTrue);
      expect(level.startLength, inInclusiveRange(2, level.target));
      expect(level.target, greaterThanOrEqualTo(lastTarget));
      expect(level.noteOn, lessThanOrEqualTo(lastOn));
      for (var i = 2; i < level.target; i++) {
        final s = level.sequence;
        expect(s[i] == s[i - 1] && s[i] == s[i - 2], isFalse);
      }
      // Total playback stays well under the 3-minute budget.
      var notes = 0;
      for (var n = level.startLength; n <= level.target; n++) {
        notes += n;
      }
      expect(notes * (level.noteOn + level.noteGap + 0.6), lessThan(150));
      lastTarget = level.target;
      lastOn = level.noteOn;
    }
    expect(EchoGenerator.generate(LevelConfig.forLevel('echo_tones', 0)).target, 3);
    expect(EchoGenerator.generate(LevelConfig.forLevel('echo_tones', 29)).target, 14);
  });

  test('deterministic per seed', () {
    final a = EchoGenerator.generate(LevelConfig.forLevel('echo_tones', 12));
    final b = EchoGenerator.generate(LevelConfig.forLevel('echo_tones', 12));
    expect(a.sequence, b.sequence);
  });

  test('playback emits each note, then input; perfect run clears', () {
    final logic = EchoLogic(const EchoLevel(sequence: [0, 1, 2, 3], startLength: 2, noteOn: 0.3, noteGap: 0.1));
    expect(logic.press(0), PressOutcome.ignored); // still watching
    final played = <int>[];
    while (logic.phase != EchoPhase.input) {
      if (logic.tick(0.02) == EchoEvent.playPad) played.add(logic.eventPad);
    }
    expect(played, [0, 1]);
    expect(logic.press(0), PressOutcome.correct);
    expect(logic.press(1), PressOutcome.roundClear);
    expect(logic.length, 3);
    _toInput(logic);
    for (final p in [0, 1]) {
      expect(logic.press(p), PressOutcome.correct);
    }
    expect(logic.press(2), PressOutcome.roundClear);
    _toInput(logic);
    [0, 1, 2].forEach(logic.press);
    expect(logic.press(3), PressOutcome.levelClear);
    expect(logic.best, 4);
    expect(logic.mistakes, 0);
  });

  test('mistakes cost lives and replay the round; three fail', () {
    final logic = EchoLogic(const EchoLevel(sequence: [0, 1, 2], startLength: 2, noteOn: 0.3, noteGap: 0.1));
    _toInput(logic);
    expect(logic.press(3), PressOutcome.mistake);
    expect(logic.lives, 2);
    _toInput(logic);
    expect(logic.length, 2);
    expect(logic.inputIndex, 0);
    expect(logic.press(1), PressOutcome.mistake);
    _toInput(logic);
    expect(logic.press(2), PressOutcome.failed);
    expect(logic.phase, EchoPhase.failed);
  });

  test('stars by mistakes', () {
    expect(EchoLogic.stars(0), 3);
    expect(EchoLogic.stars(1), 2);
    expect(EchoLogic.stars(2), 1);
  });

  testWidgets('level runs and accepts taps', (tester) async {
    await pumpGame(tester, const EchoTonesGame());
    await skipNote(tester);
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.tapAt(const Offset(100, 600));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(tester.takeException(), isNull);
  });
}
