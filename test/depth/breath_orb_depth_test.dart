import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/breath_orb/breath_orb_game.dart';
import 'package:pocket_pixels/games/breath_orb/breath_orb_logic.dart';

import 'depth_check.dart';

void main() {
  checkDepth<BreathMission>(
    const BreathOrbGame(),
    build: BreathOrbGenerator.generate,
    print: (m) => [m.pattern.name, m.cycles],
    valid: (c, m) {
      final steps = {for (final (phase, seconds) in m.pattern.steps) phase: seconds};
      expect(steps[BreathPhase.exhale], greaterThanOrEqualTo(steps[BreathPhase.inhale]!));
      expect(m.cycles, greaterThanOrEqualTo(2));
      expect(m.totalSeconds + BreathOrbGenerator.leadIn, lessThan(300));
    },
    rising: {'seconds': (m) => m.totalSeconds},
  );
}
