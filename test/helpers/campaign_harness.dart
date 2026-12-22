import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_page.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/fx.dart';
import 'package:pocket_pixels/games/adventure/shared/scene.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';

import 'game_harness.dart';

StageRun runOf(CampaignGame game, int index, {int found = 0, Map<String, dynamic>? data}) =>
    StageRun(game.spec.stageAt(index), found: found, data: data);

void _sprite(Sprite s, String name) {
  final valid = RegExp(r'^[0-9a-f.]*$');
  for (final r in s) {
    expect(r.length, s.first.length, reason: '$name rows must be equal width');
    expect(valid.hasMatch(r), isTrue, reason: '$name: $r');
  }
}

void _scene(Scene s, String name) {
  expect(s.lines, isNotEmpty, reason: name);
  for (final l in s.lines) {
    expect(l.text.length, inInclusiveRange(1, Line.maxLength), reason: '$name: ${l.text}');
    expect(l.who.length, lessThanOrEqualTo(20), reason: l.who);
  }
  for (final p in s.art.pieces) {
    _sprite(p.sprite, name);
  }
}

/// Checks every campaign must pass: story, bosses, stars and post-game data.
void checkCampaignData(CampaignGame game) {
  final spec = game.spec;
  test('${game.id}: six different worlds with a boss each', () {
    expect(spec.stages.length, 30);
    expect({for (final w in spec.worlds) w.name}.length, 6);
    expect({for (final w in spec.worlds) w.music.id, spec.bossMusic.id}.length, 7);
    expect({for (final w in spec.worlds) w.boss.name}.length, 6);
    expect({for (final s in spec.stages) s.name}.length, 30, reason: 'stage names are unique');
    for (final w in spec.worlds) {
      expect(w.stages.length, kStagesPerWorld, reason: w.name);
      expect(w.boss.lines.length, inInclusiveRange(2, 4), reason: w.boss.name);
      _scene(Scene(w.scene, w.boss.lines), w.boss.name);
      _sprite(w.boss.sprite, w.boss.name);
      for (final d in w.look.decor) {
        _sprite(d, '${w.name} map');
      }
    }
    for (final s in spec.stages) {
      expect(s.targetSeconds, inInclusiveRange(20, 300), reason: s.label);
    }
    _sprite(spec.hero, 'hero');
  });

  test('${game.id}: story and post-game', () {
    for (final s in [...spec.intro, ...spec.ending]) {
      _scene(s, 'story');
    }
    expect(spec.intro, isNotEmpty);
    expect(spec.ending, isNotEmpty);
    expect(spec.modes, isNotEmpty);
    expect({for (final m in spec.modes) m.id}.length, spec.modes.length);
    for (final (i, s) in spec.postStages.indexed) {
      expect(s.index, 30 + i);
      expect(identical(spec.stageAt(s.index), s), isTrue);
    }
  });

  test('${game.id}: every stage loads and stands still for five seconds', () {
    for (final s in [...spec.stages, ...spec.postStages]) {
      final sim = game.createSim(StageRun(s));
      for (var i = 0; i < 300; i++) {
        sim.advance(StagePad.none);
        sim.cues.clear();
      }
      expect(sim.hearts, lessThanOrEqualTo(sim.maxHearts), reason: s.label);
      expect(sim.progress.isFinite, isTrue, reason: s.label);
    }
  });
}

/// Presses everything at random on every stage and draws what happens.
void checkCampaignDrawing(CampaignGame game, {int steps = 900, void Function(StageSim sim)? prepare}) {
  testWidgets('${game.id}: every stage can be drawn while things happen', (t) async {
    for (final s in [...game.spec.stages, ...game.spec.postStages]) {
      final rng = SeededRng(s.index + 1);
      final sim = game.createSim(StageRun(s));
      prepare?.call(sim);
      final artist = game.createArtist(sim);
      final fx = StageFx();
      var x = 0.0;
      var y = 0.0;
      var held = 0;
      for (var i = 0; i < steps; i++) {
        final was = held;
        if (i % 12 == 0) {
          x = rng.nextInt(3) - 1.0;
          y = rng.nextInt(3) - 1.0;
          held = rng.nextInt(16);
        }
        sim
          ..advance(
            StagePad(
              x: x,
              y: y,
              held: held,
              pressed: held & ~was,
              drag: Offset(x * 2, y * 2),
              taps: i % 90 == 0 ? [Offset(20.0 + rng.nextInt(140), 60.0 + rng.nextInt(220))] : const [],
            ),
          )
          ..cues.clear();
        if (i % 9 != 0) continue;
        final rec = PictureRecorder();
        artist.paint(Canvas(rec), StageLook(time: sim.time, reduceMotion: i.isEven, shapeMode: i % 3 == 0, fx: fx));
        rec.endRecording().dispose();
      }
      expect(t.takeException(), isNull, reason: s.label);
    }
  });
}

/// Skips scenes until the stage itself runs.
Future<void> skipScenes(WidgetTester t) async {
  await skipNote(t);
  await t.pump(const Duration(milliseconds: 50));
  if (find.byType(ScenePlayer).evaluate().isNotEmpty) {
    await t.tap(find.text('SKIP'));
    await t.pump(const Duration(milliseconds: 50));
  }
  expect(find.byType(StageView), findsOneWidget);
}

/// Plays a first, a middle, the last and the post-game stages on screen, and
/// the ending with its credits.
void checkCampaignOnScreen(CampaignGame game) {
  for (final index in [0, 12, 24, for (final s in game.spec.postStages) s.index]) {
    testWidgets('${game.id}: stage index $index runs and can be won', (t) async {
      final c = await pumpGame(t, game, level: index);
      await skipScenes(t);
      final view = t.state<StageViewState>(find.byType(StageView));
      final area = t.getRect(find.byType(PixelViewport));
      for (var i = 0; i < 30; i++) {
        await t.pump(const Duration(milliseconds: 16));
      }
      await t.tapAt(area.bottomRight - const Offset(40, 40));
      await t.dragFrom(area.center, const Offset(20, 30));
      for (var i = 0; i < 60; i++) {
        await t.pump(const Duration(milliseconds: 16));
      }
      expect(t.takeException(), isNull);
      view.sim
        ..failed = false
        ..won = true;
      for (var i = 0; i < 150 && find.text('LEVEL CLEAR!').evaluate().isEmpty; i++) {
        await t.pump(const Duration(milliseconds: 40));
      }
      expect(find.text('LEVEL CLEAR!'), findsOneWidget);
      final p = c.read(progressProvider);
      if (index < 30) {
        expect(p.peekGame(game.id)!.level(index).stars, greaterThanOrEqualTo(1));
        expect(p.peekCampaign(game.id)!.goal(index) & Goal.clear, Goal.clear);
      } else {
        expect(p.peekGame(game.id)!.levels, isEmpty);
        expect(p.peekCampaign(game.id)!.records, isNotEmpty);
      }
      await t.pump(const Duration(seconds: 3));
    });
  }

  testWidgets('${game.id}: the last boss leads to the ending and THE END', (t) async {
    final c = await pumpGame(t, game, level: 29);
    await skipNote(t);
    await t.pump(const Duration(milliseconds: 50));
    expect(find.byType(ScenePlayer), findsOneWidget, reason: 'the boss talks first');
    await skipScenes(t);
    t.state<StageViewState>(find.byType(StageView)).sim.won = true;
    for (var i = 0; i < 80 && find.byType(ScenePlayer).evaluate().isEmpty; i++) {
      await t.pump(const Duration(milliseconds: 40));
    }
    expect(find.byType(ScenePlayer), findsOneWidget, reason: 'the ending plays');
    expect(c.read(progressProvider).peekCampaign(game.id)!.endingSeen, isTrue);
    await t.tap(find.text('SKIP'));
    await t.pump(const Duration(milliseconds: 50));
    expect(find.byType(CreditsRoll), findsOneWidget);
    await t.tap(find.byType(CreditsRoll));
    await t.pump(const Duration(milliseconds: 50));
    expect(find.text('THE END'), findsOneWidget);
    await t.tap(find.byType(CreditsRoll));
    await t.pump(const Duration(milliseconds: 50));
    expect(find.text('LEVEL CLEAR!'), findsOneWidget);
    await t.pump(const Duration(seconds: 3));
  });
}

/// A way to act: gives the pad for step [i] of an attack.
typedef Tactic = StagePad Function(int i);

/// Whether one of [tactics] gets through [steps] steps of a freshly made fight
/// without a hit.
bool canDodge(StageSim Function() fresh, List<Tactic> tactics, {int steps = 400, bool Function(StageSim s)? until}) {
  for (final tactic in tactics) {
    final sim = fresh();
    final before = sim.hits;
    var i = 0;
    for (; i < steps && sim.hits == before && !(until?.call(sim) ?? false); i++) {
      sim.advance(tactic(i));
      sim.cues.clear();
    }
    if (sim.hits == before) return true;
  }
  return false;
}
