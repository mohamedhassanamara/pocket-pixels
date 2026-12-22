import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/casino/casino_game.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/pixel_slots/pixel_slots_logic.dart';
import 'package:pocket_pixels/games/pixel_slots/pixel_slots_sprites.dart';
import 'package:pocket_pixels/games/pixel_slots/pixel_slots_view.dart';

class PixelSlotsGame extends CasinoGame {
  const PixelSlotsGame();

  @override
  String get id => 'pixel_slots';
  @override
  String get title => 'Pixel Slots';
  @override
  String get tagline => 'Three reels, one line, one lever.';
  @override
  String get howToPlay =>
      'Pick a bet, then pull the lever or tap SPIN.\nThree alike on the middle line pay, and so do two cherries.\n'
      'Tap i to see the real odds.';
  @override
  Sprite get iconSprite => SlotSprites.icon;
  @override
  List<Sprite> get sprites => SlotSprites.symbols;

  @override
  bool get lowStakes => true;

  @override
  List<TableMission> get tables => _tables;

  static final List<TableMission> _tables = [
    TableMission.play('Play 10 spins', rounds: 10),
    TableMission.streak('Win 2 in a row within 25 spins', need: 2, rounds: 25),
    TableMission.count('See 2+ cherries on 3 of 15 spins', 'cherries', need: 3, rounds: 15),
    TableMission.count('Land 3 of a kind within 20 spins', 'triple', need: 1, rounds: 20),
    TableMission.count('Land 2 triples within 30 spins', 'triple', need: 2, rounds: 30),
    TableMission.net('Be level or ahead after 15 spins', need: 0, rounds: 15),
    TableMission.play('Play 20 spins', rounds: 20),
    TableMission.wins('Win 4 times within 15 spins', need: 4, rounds: 15),
    TableMission.count('See 2+ cherries on 6 of 25 spins', 'cherries', need: 6, rounds: 25),
    TableMission.collect('Land a triple and 2+ cherries within 12 spins', const ['triple', 'cherries'], rounds: 12),
    TableMission.streak('Win 3 in a row within 40 spins', need: 3, rounds: 40),
    TableMission.net('Be level or ahead after 25 spins', need: 0, rounds: 25),
    TableMission.count('Land 3 triples within 40 spins', 'triple', need: 3, rounds: 40),
    TableMission.wins('Win 8 times within 25 spins', need: 8, rounds: 25),
    TableMission.net('Be 20 chips up after 20 spins', need: 20, rounds: 20),
  ];

  @override
  OddsInfo get odds => OddsInfo(
    sections: [
      OddsSection('ANY BET', [
        for (final s in SlotSymbol.values.reversed) OddsRow('3 ${s.label}', SlotModel.tripleChance(s), 'x${s.triple}'),
        OddsRow('EXACTLY 2 CHERRY', SlotModel.distribution[SlotModel.twoCherryPay] ?? 0, 'x${SlotModel.twoCherryPay}'),
        OddsRow('NO WIN', SlotModel.distribution[0] ?? 0, '0'),
      ], rtp: SlotModel.rtp),
    ],
    note: 'Each reel has ${SlotModel.stops} stops, all equally likely. Every spin is new and forgets the last one.',
  );

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      PixelSlotsView(game: this, config: config, onFinish: onFinish);
}
