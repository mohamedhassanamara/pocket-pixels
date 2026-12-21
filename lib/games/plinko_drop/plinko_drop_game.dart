import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/casino/casino_game.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/plinko_drop/plinko_drop_logic.dart';
import 'package:pocket_pixels/games/plinko_drop/plinko_drop_view.dart';

class PlinkoDropGame extends CasinoGame {
  const PlinkoDropGame();

  @override
  String get id => 'plinko_drop';
  @override
  String get title => 'Plinko Drop';
  @override
  String get tagline => 'Drop a chip through the pegs.';
  @override
  String get howToPlay =>
      'Pick low, medium or high risk.\nDrop a chip. Each peg is a fair left or right.\n'
      'The slot shows how much of the bet you get back.';
  @override
  Sprite get iconSprite => const [
    '......d44d......',
    '.....dd44dd.....',
    '.....444444.....',
    '.....dd44dd.....',
    '......d44d......',
    '................',
    '.......cc.......',
    '.......cc.......',
    '................',
    '....cc....cc....',
    '....cc....cc....',
    '................',
    '4..4..4..4..4..4',
    '4774664884664774',
    '4774664884664774',
    '4444444444444444',
  ];
  @override
  List<TableMission> get tables => PlinkoTables.all;

  @override
  OddsInfo get odds => OddsInfo(
    sections: [
      for (final r in PlinkoRisk.values)
        OddsSection('${r.label} RISK', [
          for (var s = 0; s < Board.rows ~/ 2; s++)
            OddsRow('Slot ${s + 1} or ${Board.slots - s}', 2 * Board.chance(s), 'x${r.multiplier(s)}'),
          OddsRow('Slot ${Board.rows ~/ 2 + 1}', Board.chance(Board.rows ~/ 2), 'x${r.multiplier(Board.rows ~/ 2)}'),
        ], rtp: r.rtp(10)),
    ],
    note:
        'At each of the ${Board.rows} pegs the chip goes left or right with equal chance. '
        'All choices are drawn before the chip falls, and the chip follows them.',
  );

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      PlinkoDropView(game: this, config: config, onFinish: onFinish);
}
