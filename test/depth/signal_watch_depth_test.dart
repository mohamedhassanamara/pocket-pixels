import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/signal_watch/signal_watch_game.dart';
import 'package:pocket_pixels/games/signal_watch/signal_watch_logic.dart';

import 'depth_check.dart';

void main() {
  checkDepth<SignalLevel>(
    const SignalWatchGame(),
    build: SignalWatchGenerator.generate,
    print: (l) => [l.wanted, l.window, for (final b in l.blips) (b.kind.index, b.radius)],
    valid: (c, l) {
      expect(l.targets, greaterThanOrEqualTo(4));
      expect(l.targets, lessThan(l.blips.length ~/ 2));
      expect(l.length, lessThan(95));
      expect(l.window, greaterThan(0.65));
      expect(l.blips.where((b) => b.isTarget).every((b) => b.kind == l.wanted), isTrue);
      for (var i = 1; i < l.blips.length; i++) {
        expect(l.blips[i].at - l.blips[i - 1].at, greaterThan(l.window));
      }
    },
    rising: {'length': (l) => l.length},
    falling: {'window': (l) => l.window, 'share of targets': (l) => l.targets / l.blips.length},
  );
}
