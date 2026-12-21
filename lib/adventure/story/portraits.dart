import 'package:pocket_pixels/adventure/hero/hero_look.dart';
import 'package:pocket_pixels/adventure/story/story_models.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/boss_duel/boss_data.dart';

abstract final class Portraits {
  /// Fern, a hedgehog mapmaker with a pencil behind one ear.
  static const Sprite fern = [
    '.....f..f..f....',
    '..f.ffffffff.f..',
    '...ffffffffff7..',
    '.fffffffffff75f.',
    '..ffffeeeeff7f..',
    'fffffeeeeeef7fff',
    '.fffeeeeeeeeff..',
    'ffffe00ee00effff',
    '.fffe04ee04effff',
    'ffffeeeeeeeeeff.',
    '.ffeedee0eedeff.',
    '..ffeeeeeeeeff..',
    '...ffeee5eeff...',
    '....999999999...',
    '...9999449999...',
    '..999994499999..',
  ];

  /// Elder Turnip, who is in fact a turnip.
  static const Sprite turnip = [
    '...8...88..8....',
    '...88.888.88....',
    '....888998......',
    '.....8998.......',
    '....dddddd......',
    '..dddddddddd....',
    '.dddddddddddd...',
    '.dd44dddd44dd...',
    '.d4004dd4004d...',
    '.d4044444044d...',
    '..4444444444....',
    '..4433333344....',
    '..4333553334....',
    '...33333333.....',
    '....333333......',
    '......33........',
  ];

  static const List<Sprite> all = [fern, turnip];

  static Sprite? of(Speaker s, StoryChapter chapter, HeroLook hero) => switch (s) {
    Speaker.hero => hero.idle,
    Speaker.fern => fern,
    Speaker.turnip => turnip,
    Speaker.boss => BossData.all[chapter.bossIndex].sprite,
    Speaker.narrator => null,
  };

  static String nameOf(Speaker s, StoryChapter chapter, String heroName) => switch (s) {
    Speaker.hero => heroName,
    Speaker.fern => 'Fern',
    Speaker.turnip => 'Elder Turnip',
    Speaker.boss => BossData.all[chapter.bossIndex].name,
    Speaker.narrator => '',
  };
}
