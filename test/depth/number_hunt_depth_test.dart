import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/number_hunt/number_hunt_game.dart';
import 'package:pocket_pixels/games/number_hunt/number_hunt_logic.dart';

import 'depth_check.dart';

void main() {
  checkDepth<NumberHuntLevel>(
    const NumberHuntGame(),
    build: NumberHuntGenerator.generate,
    print: (l) => [l.numbers, l.tileColors, l.textColors, l.first, l.down],
    valid: (c, l) {
      expect(l.numbers.toSet(), {for (var n = 1; n <= l.count; n++) n});
      final labels = {for (var n = 1; n <= l.count; n++) l.label(n)};
      expect(labels, hasLength(l.count));
      expect(labels.every((n) => n >= 1 && n <= 99), isTrue);
      expect(l.label(1) > l.label(2), c.has(LevelModifier.reverse));
    },
    rising: {'cells': (l) => l.count, 'coloured tiles': (l) => l.tileColors.where((t) => t >= 0).length},
  );
}
