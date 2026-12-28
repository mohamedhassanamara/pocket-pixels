import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/casino/casino_game.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/scratch_win/scratch_win_logic.dart';
import 'package:pocket_pixels/games/scratch_win/scratch_win_sprites.dart';
import 'package:pocket_pixels/games/scratch_win/scratch_win_view.dart';

class ScratchWinGame extends CasinoGame {
  const ScratchWinGame();

  @override
  String get id => 'scratch_win';
  @override
  String get title => 'Scratch & Win';
  @override
  String get tagline => 'Rub off the foil, find three alike.';
  @override
  String get howToPlay =>
      'Pick a theme and a price, then buy a card.\nRub the foil with a finger, or tap REVEAL.\n'
      'Three alike pay the prize shown above the card.';
  @override
  Sprite get iconSprite => ScratchSprites.icon;
  @override
  List<Sprite> get sprites => [...ScratchSprites.garden, ...ScratchSprites.ocean, ...ScratchSprites.space];

  @override
  bool get lowStakes => true;

  @override
  List<TableMission> get tables => _tables;

  static final List<TableMission> _tables = [
    TableMission.play('Scratch 6 cards', rounds: 6),
    TableMission.wins('Find 2 prizes within 12 cards', need: 2, rounds: 12),
    TableMission.collect('Win in all 3 themes within 20 cards', [
      for (final t in ScratchTheme.values) ScratchModel.winTag(t),
    ], rounds: 20),
    TableMission.count('Find x${ScratchModel.bigPays} or more within 12 cards', 'x5plus', need: 1, rounds: 12),
    TableMission.count('Find x${ScratchModel.hugePays} or more within 20 cards', 'x8plus', need: 1, rounds: 20),
    TableMission.net('Be level or ahead after 10 cards', need: 0, rounds: 10),
    TableMission.play('Scratch 12 cards', rounds: 12),
    TableMission.wins('Find 4 prizes within 18 cards', need: 4, rounds: 18),
    TableMission.count('Find x${ScratchModel.bigPays} or more twice within 25 cards', 'x5plus', need: 2, rounds: 25),
    TableMission.streak('Find 2 prizes in a row within 18 cards', need: 2, rounds: 18),
    TableMission.net('Be level or ahead after 18 cards', need: 0, rounds: 18),
    TableMission.collect('Win in all 3 themes within 12 cards', [
      for (final t in ScratchTheme.values) ScratchModel.winTag(t),
    ], rounds: 12),
    TableMission.wins('Find 5 prizes within 25 cards', need: 5, rounds: 25),
    TableMission.count('Find x${ScratchModel.hugePays} or more within 12 cards', 'x8plus', need: 1, rounds: 12),
    TableMission.net('Be 10 chips up after 15 cards', need: 10, rounds: 15),
  ];

  @override
  OddsInfo get odds => OddsInfo(
    sections: [
      for (final t in ScratchTheme.values)
        OddsSection(t.label, [
          for (final p in t.prizes.reversed) OddsRow('3 ${p.name}', p.weight / ScratchModel.total, 'x${p.pays}'),
          OddsRow('NO PRIZE', 1 - t.hitRate, '0'),
        ], rtp: t.rtp),
    ],
    note:
        'The prize is drawn when you buy the card. A card without a prize gets random pictures, never three alike. '
        'Pairs there are chance and mean nothing.',
  );

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      ScratchWinView(game: this, config: config, onFinish: onFinish);
}
