import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/arrow_flanker/arrow_flanker_logic.dart';
import 'package:pocket_pixels/games/block_drop/block_drop_logic.dart';
import 'package:pocket_pixels/games/brick_bounce/brick_bounce_levels.dart';
import 'package:pocket_pixels/games/bubble_pop/bubble_pop_logic.dart';
import 'package:pocket_pixels/games/color_clash/color_clash_logic.dart';
import 'package:pocket_pixels/games/crate_push/crate_push_generator.dart';
import 'package:pocket_pixels/games/depth/rhythm.dart';
import 'package:pocket_pixels/games/echo_tones/echo_tones_logic.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/games/gem_swap/gem_swap_logic.dart';
import 'package:pocket_pixels/games/go_no_go/go_no_go_logic.dart';
import 'package:pocket_pixels/games/grid_recall/grid_recall_logic.dart';
import 'package:pocket_pixels/games/koi_pond/koi_pond_logic.dart';
import 'package:pocket_pixels/games/laser_mirrors/laser_mirrors_logic.dart';
import 'package:pocket_pixels/games/light_flip/light_flip_logic.dart';
import 'package:pocket_pixels/games/market_list/market_list_logic.dart';
import 'package:pocket_pixels/games/n_back_blocks/n_back_blocks_logic.dart';
import 'package:pocket_pixels/games/number_hunt/number_hunt_logic.dart';
import 'package:pocket_pixels/games/odd_one_out/odd_one_out_logic.dart';
import 'package:pocket_pixels/games/pipe_flow/pipe_flow_generator.dart';
import 'package:pocket_pixels/games/pixel_pairs/pixel_pairs_logic.dart';
import 'package:pocket_pixels/games/quick_count/quick_count_logic.dart';
import 'package:pocket_pixels/games/room_shift/room_shift_logic.dart';
import 'package:pocket_pixels/games/signal_watch/signal_watch_logic.dart';
import 'package:pocket_pixels/games/slide_15/slide_15_logic.dart';
import 'package:pocket_pixels/games/steady_path/steady_path_logic.dart';
import 'package:pocket_pixels/games/tidy_up/tidy_up_logic.dart';
import 'package:pocket_pixels/games/tone_pairs/tone_pairs_logic.dart';
import 'package:pocket_pixels/games/trail_recall/trail_recall_logic.dart';

/// What a player notices at first sight, leaving out where chance put things.
/// Two levels with the same look feel like the same level.
final Map<String, List<Object?> Function(LevelConfig c)> looks = {
  'light_flip': (c) {
    final l = LightFlipGenerator.generate(c);
    return [l.size, l.gaps, l.optimal, c.vary(FlipScramble.values, salt: 1)];
  },
  'slide_15': (c) {
    final l = Slide15Generator.generate(c);
    return [l.size, l.picture, l.route, l.descending];
  },
  'pipe_flow': (c) {
    final l = PipeFlowGenerator.generate(c);
    return [l.size, l.colors, c.vary(PipeStyle.values), if (l.size > 4) c.vary(PipeGround.values, salt: 1)];
  },
  'crate_push': (c) {
    final l = CratePushGenerator.generate(c);
    return [l.width, l.height, l.crates.length, c.vary(CratePlan.values), c.vary(CrateGoals.values, salt: 1)];
  },
  'brick_bounce': (c) => [
    BrickLevels.generate(c).rows,
    c.vary(BrickPattern.values),
    c.vary(BrickPaint.values, salt: 1),
  ],
  'block_drop': (c) {
    final m = BlockMission.forLevel(c);
    return [m.kind, m.target, m.garbage, if (m.garbage > 0) m.pile];
  },
  'gem_swap': (c) {
    final l = GemSwapGenerator.generate(c);
    return [l.kinds, l.colors.keys.toList(), l.acorns, if (l.iceCount > 0) c.vary(IceField.values)];
  },
  'laser_mirrors': (c) {
    final l = LaserGenerator.generate(c);
    return [l.cols, l.rows, l.tray, l.crystals, c.vary(LaserWalls.values)];
  },
  'pixel_pairs': (c) {
    final l = PixelPairsGenerator.generate(c);
    return [l.cols, l.rows, l.pairs, l.swapEvery];
  },
  'echo_tones': (c) => [EchoGenerator.targetFor(c), c.vary(EchoTune.values)],
  'grid_recall': (c) {
    final l = GridRecallGenerator.generate(c);
    return [l.size, l.patterns.first.length, c.vary(RecallShape.values)];
  },
  'n_back_blocks': (c) {
    final l = NBackGenerator.generate(c);
    return [l.n, l.length, c.vary(NBackField.values)];
  },
  'market_list': (c) {
    final l = MarketGenerator.generate(c, foodCount: 18);
    return [l.cols, l.shelf.length, l.list.length, l.ordered, l.backwards];
  },
  'room_shift': (c) {
    final l = RoomShiftGenerator.generate(c);
    return [
      l.rounds.length,
      l.totalChanges,
      c.vary(RoomCase.values),
      c.vary(const [0, 1, 2], salt: 1),
    ];
  },
  'trail_recall': (c) {
    final l = TrailRecallGenerator.generate(c);
    return [l.size, l.trails.first.length, c.vary(TrailStyle.values)];
  },
  'tone_pairs': (c) {
    final l = TonePairsGenerator.generate(c);
    return [
      l.columns,
      l.pairs,
      l.gap,
      l.singles,
      c.vary(const [0, 1, 2]),
    ];
  },
  'color_clash': (c) {
    final l = ColorClashGenerator.generate(c);
    return [l.colorCount, l.trials.length, c.vary(Rhythm.values)];
  },
  'number_hunt': (c) {
    final l = NumberHuntGenerator.generate(c);
    return [l.size, l.step, l.first > l.step, l.down, if (l.hasDistractors) c.vary(HuntPaint.values, salt: 1)];
  },
  'go_no_go': (c) => [
    GoNoGoGenerator.generate(c).stimuli.length,
    c.vary(Rhythm.values),
    c.vary(CritterPath.values, salt: 1),
  ],
  'arrow_flanker': (c) {
    final l = FlankerGenerator.generate(c);
    return [
      l.directions,
      l.trials.length,
      c.vary(Rhythm.values),
      if (c.tier >= 10) c.vary(FlankerDrift.values, salt: 1),
    ];
  },
  'steady_path': (c) => [SteadyGenerator.generate(c).cell, c.vary(SteadyStyle.values)],
  'odd_one_out': (c) {
    final l = OddOneOutGenerator.generate(c);
    return [
      for (final b in l.boards) b.size,
      c.vary(OddTheme.values),
      if (c.vary(OddTheme.values) != OddTheme.mixed) c.vary(OddKind.values, salt: 1),
    ];
  },
  'signal_watch': (c) => [SignalWatchGenerator.generate(c).wanted, c.vary(SignalTrack.values)],
  'quick_count': (c) => [QuickCountGenerator.generate(c).rounds.length, c.vary(CrowdShape.values)],
  'bubble_pop': (c) {
    final l = BubblePopGenerator.generate(c);
    return [l.byGlyph, l.target, l.stream];
  },
  'tidy_up': (c) => [TidyUpGenerator.generate(c).items.length, c.vary(TidyTheme.values)],
  'koi_pond': (c) {
    final l = KoiPondGenerator.generate(c);
    return [l.lilies.length, l.rocks.length, c.vary(PondShape.values)];
  },
};

void main() {
  for (final MapEntry(key: id, value: look) in looks.entries) {
    test('$id: neighbouring levels look different', () {
      final game = gameRegistry.firstWhere((g) => g.id == id);
      // The first ten levels teach the plain rules and may look alike.
      final all = [for (var i = 10; i < kDepthLevels; i++) '${look(LevelConfig.world(game, i))}'];
      var same = 0;
      var run = 1;
      var longest = 1;
      for (var i = 1; i < all.length; i++) {
        run = all[i] == all[i - 1] ? run + 1 : 1;
        if (run > 1) same++;
        if (run > longest) longest = run;
      }
      final kinds = all.toSet().length;
      printOnFailure('$id: $kinds looks, $same like the one before, longest run $longest');
      expect(kinds, greaterThanOrEqualTo(20));
      expect(longest, lessThanOrEqualTo(3));
      expect(same, lessThanOrEqualTo(12));
    });
  }

  group('the rota of styles', () {
    LevelConfig at(int i, [String series = 'x']) =>
        LevelConfig(levelIndex: i, seed: i * 31, difficulty: 0.5, series: series);

    test('deals every style once a round and none twice in a row', () {
      for (var n = 2; n < 20; n++) {
        final styles = [for (var i = 0; i < n; i++) i];
        final got = [for (var i = 0; i < 400; i++) at(i).vary(styles)];
        for (var i = 1; i < got.length; i++) {
          expect(got[i], isNot(got[i - 1]), reason: '$n styles, level ${i + 1}');
        }
        for (var k = 0; k + n <= 400; k += n) {
          expect(got.sublist(k, k + n).toSet(), hasLength(n));
        }
      }
    });

    test('differs between series and salts, and stays the same when asked again', () {
      const styles = [0, 1, 2, 3, 4, 5];
      List<int> run(String series, int salt) => [for (var i = 0; i < 30; i++) at(i, series).vary(styles, salt: salt)];
      expect(run('a', 0), run('a', 0));
      expect(run('a', 0), isNot(run('b', 0)));
      expect(run('a', 0), isNot(run('a', 1)));
    });
  });

  test('every way over the slide board visits each cell once', () {
    for (final r in SlideRoute.values) {
      for (var size = 3; size <= 5; size++) {
        expect(r.cells(size).toSet(), hasLength(size * size), reason: '${r.name} $size');
      }
    }
    expect(SlideRoute.spiral.cells(3), [0, 1, 2, 5, 8, 7, 6, 3, 4]);
    expect(SlideRoute.snake.cells(3), [0, 1, 2, 5, 4, 3, 6, 7, 8]);
  });

  test('recall shapes light the right number of cells, mirrored ones in pairs', () {
    final rng = SeededRng(5);
    for (final shape in RecallShape.values) {
      for (final (size, lit) in [(3, 3), (3, 4), (4, 6), (5, 9), (6, 12)]) {
        final p = shape.draw(rng, size, lit);
        expect(p, hasLength(lit), reason: shape.name);
        if (shape == RecallShape.mirrored && lit.isEven) {
          expect({for (final i in p) i ~/ size * size + size - 1 - i % size}, p);
        }
      }
    }
  });

  test('a rhythm only changes the order', () {
    final items = [for (var i = 0; i < 20; i++) i ~/ 7];
    for (final r in Rhythm.values) {
      expect(r.arrange(SeededRng(3), items)..sort(), items, reason: r.name);
    }
  });

  test('junk piles leave an opening in every row', () {
    for (final pile in JunkPile.values) {
      for (var seed = 0; seed < 40; seed++) {
        final b = BlockBoard()..addGarbage(10, SeededRng(seed), pile: pile);
        expect(b.junkRows, 10, reason: pile.name);
        for (var y = 10; y < 20; y++) {
          expect(b.rowFull(y), isFalse, reason: pile.name);
        }
      }
    }
  });
}
