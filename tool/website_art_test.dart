import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/difficulty.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_sprites.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/scene.dart';
import 'package:pocket_pixels/games/game_registry.dart';

import '../test/helpers/game_harness.dart';

/// Exports the art of the website from the app itself, so that both always
/// show the same games:
///
///     flutter test tool/website_art_test.dart
///
/// Writes `website/src/art.json` (sprites, names, difficulty curve) and one
/// picture per game at art resolution into `website/public/shots/`.
const _src = 'website/src/art.json';
const _shots = 'website/public/shots';

/// Which level of a game makes a good picture. The usual one has no modifiers.
const _usual = 45;
const _levels = <String, int>{'tidy_up': 30, 'pixel_paint': 30, 'light_flip': 30, 'room_shift': 30};

/// Seconds to wait before the picture is taken; 2.5 where nothing is said.
const _waits = <String, double>{'bubble_pop': 11, 'breath_orb': 9, 'mine_runner': 5.2, 'go_no_go': 3.2};

/// Taps before the picture, in art pixels, half a second apart.
const _taps = <String, List<(double, double)>>{
  'lantern_drift': [(40, 150), (90, 110), (140, 170), (70, 200), (120, 90)],
  'pixel_pairs': [(66, 100), (112, 130)],
  'tone_pairs': [(66, 80), (112, 120)],
  'pixel_paint': [(84, 110), (90, 116), (96, 110)],
  'number_hunt': [(90, 160)],
};

/// Adventure games where the hero walks right for a moment first.
const _walks = <String, double>{'pixel_quest': 1.6, 'hollow_blade': 0.8, 'knight_brawl': 1.2, 'shadow_step': 0.5};

void main() {
  setUpAll(() async {
    final font = File('assets/fonts/PressStart2P-Regular.ttf').readAsBytesSync();
    await (FontLoader('PressStart2P')..addFont(Future.syncValue(ByteData.sublistView(font)))).load();
  });

  test('sprites and names', () {
    Map<String, Object> bossesOf(CampaignGame g) => {
      'game': g.id,
      'hero': g.spec.hero,
      'heroName': g.spec.heroName,
      'bosses': [
        for (final w in g.spec.worlds) {'name': w.boss.name, 'world': w.name, 'sprite': w.boss.sprite},
      ],
    };
    File(_src).writeAsStringSync(
      '${jsonEncode({
        'palette': [for (final c in Palette.standard.colors) '#${c.toARGB32().toRadixString(16).substring(2)}'],
        'games': [
          for (final g in gameRegistry) {'id': g.id, 'title': g.title, 'tagline': g.tagline, 'category': g.category.name, 'icon': g.iconSprite},
        ],
        'campaigns': [for (final g in gameRegistry)
          if (g is CampaignGame) bossesOf(g)],
        'difficulty': [for (var i = 0; i < kDepthLevels; i++) double.parse(difficultyFor(i).toStringAsFixed(4))],
        'fox': [for (final f in QuestSprites.hero.first) f.right],
        'things': {'cloud': QuestSprites.cloud, 'coin': QuestSprites.coin, 'coinThin': QuestSprites.coinThin, 'bell': QuestSprites.bell, 'tree': QuestSprites.tree, 'flower': QuestSprites.flower, 'gem': QuestSprites.gem, 'rock': QuestSprites.rock, 'palm': QuestSprites.palm, 'pyramid': QuestSprites.pyramid, 'pine': QuestSprites.pine, 'snowman': QuestSprites.snowman},
      })}\n',
    );
  });

  for (final game in gameRegistry) {
    testWidgets('picture of ${game.id}', (t) async {
      await pumpGame(t, game, level: _levels[game.id] ?? (game.hasWorlds ? _usual : 0));
      await t.pump(const Duration(milliseconds: 50));
      await skipNote(t);
      await t.pump(const Duration(milliseconds: 50));
      if (find.byType(ScenePlayer).evaluate().isNotEmpty) await t.tap(find.text('SKIP'));
      final view = find.byType(PixelViewport).first;
      final box = t.getRect(find.descendant(of: view, matching: find.byType(ClipRect)).first);
      Offset at(double x, double y) => box.topLeft + Offset(x, y) * (box.width / kGameSize.width);
      final frames = ((_waits[game.id] ?? 2.5) * 30).round();
      for (var i = 0; i < frames; i++) {
        await t.pump(const Duration(milliseconds: 33));
      }
      for (final (x, y) in _taps[game.id] ?? const <(double, double)>[]) {
        await t.tapAt(at(x, y));
        for (var i = 0; i < 15; i++) {
          await t.pump(const Duration(milliseconds: 33));
        }
      }
      if (_walks[game.id] case final seconds?) {
        final thumb = await t.startGesture(game.id == 'pixel_quest' ? at(48, 283) : at(58, 282));
        for (var i = 0; i < seconds * 30; i++) {
          await t.pump(const Duration(milliseconds: 33));
        }
        await thumb.up();
      }
      var r = t.renderObject(view);
      while (!r.isRepaintBoundary) {
        r = r.parent!;
      }
      final layer = r.debugLayer! as OffsetLayer;
      final image = await t.runAsync(() => layer.toImage(box, pixelRatio: kGameSize.width / box.width));
      final png = await t.runAsync(() => image!.toByteData(format: ui.ImageByteFormat.png));
      File('$_shots/${game.id}.png').writeAsBytesSync(png!.buffer.asUint8List());
      await t.pumpWidget(const SizedBox());
    });
  }
}
