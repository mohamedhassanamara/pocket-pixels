import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/casino/casino_game.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/pixel_derby/pixel_derby_logic.dart';
import 'package:pocket_pixels/games/pixel_derby/pixel_derby_sprites.dart';
import 'package:pocket_pixels/games/pixel_derby/pixel_derby_view.dart';

class PixelDerbyGame extends CasinoGame {
  const PixelDerbyGame();

  /// The field shown on the odds page; made like any other.
  static final DerbyField sampleField = DerbyField.generate(SeededRng(20));

  @override
  String get id => 'pixel_derby';
  @override
  String get title => 'Pixel Derby';
  @override
  String get tagline => 'Six silly horses, one short race.';
  @override
  String get howToPlay =>
      'Tap a horse, then WIN, PLACE (top 2) or SHOW (top 3).\nEvery race has a new field.\n'
      'Tap 4x to speed the race up.';
  @override
  Sprite get iconSprite => const [
    '................',
    '........f.f.....',
    '.......1fff.....',
    '......11ffff....',
    '.....11ff0fff...',
    '....11ffffffff..',
    '....1fffffffff..',
    '...11fffff.fff..',
    '...1fffff.......',
    '..11fffff.......',
    '..1ffffff.......',
    '.5555555555.....',
    '.5444444445.....',
    '.5555555555.....',
    '..ffffffff......',
    '................',
  ];
  @override
  List<Sprite> get sprites => DerbySprites.all;
  @override
  List<TableMission> get tables => DerbyTables.all;

  @override
  OddsInfo get odds {
    final f = sampleField;
    return OddsInfo(
      sections: [
        for (final b in DerbyBet.values)
          OddsSection('${b.label} (SAMPLE)', [
            for (var h = 0; h < derbyHorses; h++) OddsRow(f.names[h], f.chance(b, h), f.oddsText(b, h)),
          ], rtp: [for (var h = 0; h < derbyHorses; h++) f.rtp(b, h, 10)].reduce((a, c) => a + c) / derbyHorses),
      ],
      note:
          'A sample field; each race has its own, and the slip shows the real chance of your bet. '
          'Odds of 3/1 pay 3 chips per chip bet and return the bet. Every bet in every field has an RTP of '
          '${(DerbyField.minRtp * 100).round()}-${(DerbyField.maxRtp * 100).round()}%; above is the average. '
          'Each horse has a strength: its chance to win is its share of the total, and later places are drawn '
          'the same way from the rest. Form is ${DerbyField.formRuns} practice runs drawn like the race. '
          'The order is drawn before the start.',
    );
  }

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      PixelDerbyView(game: this, config: config, onFinish: onFinish);
}
