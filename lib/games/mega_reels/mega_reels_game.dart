import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/casino/bankroll.dart';
import 'package:pocket_pixels/casino/casino_game.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/mega_reels/mega_reels_logic.dart';
import 'package:pocket_pixels/games/mega_reels/mega_reels_odds.dart';
import 'package:pocket_pixels/games/mega_reels/mega_reels_sprites.dart';
import 'package:pocket_pixels/games/mega_reels/mega_reels_view.dart';

class MegaReelsGame extends CasinoGame {
  const MegaReelsGame();

  @override
  String get id => 'mega_reels';
  @override
  String get title => 'Mega Reels';
  @override
  String get tagline => 'Five reels, up to 20 lines, free spins.';
  @override
  String get howToPlay =>
      'Your bet is the total, shared by all lines.\n3 or more alike from the left pay. WILD fits any symbol.\n'
      '3 gifts anywhere start ${MegaModel.freeSpins} free spins.';
  @override
  Sprite get iconSprite => MegaSprites.icon;
  @override
  List<Sprite> get sprites => MegaSprites.symbols;

  @override
  List<TableMission> get tables => _tables;

  static final List<TableMission> _tables = [
    TableMission.play('Play 8 spins', rounds: 8),
    TableMission.count('Line up 4 or more within 12 spins', 'four', need: 1, rounds: 12),
    TableMission.wins('Win more than the bet twice in 12 spins', need: 2, rounds: 12),
    TableMission.count('Use a wild in a line on 3 of 15 spins', 'wild', need: 3, rounds: 15),
    TableMission.count('Start free spins within 30 spins', 'free', need: 1, rounds: 30),
    TableMission.net('Be level or ahead after 15 spins', need: 0, rounds: 15),
    TableMission.play('Play 15 spins', rounds: 15),
    TableMission.count('Use a wild in a line on 5 of 25 spins', 'wild', need: 5, rounds: 25),
    TableMission.count('Line up 4 or more twice within 20 spins', 'four', need: 2, rounds: 20),
    TableMission.collect('Line up 4 and use a wild within 12 spins', const ['four', 'wild'], rounds: 12),
    TableMission.wins('Win more than the bet 4 times in 25 spins', need: 4, rounds: 25),
    TableMission.net('Be level or ahead after 25 spins', need: 0, rounds: 25),
    TableMission.count('Line up 4 or more 3 times within 30 spins', 'four', need: 3, rounds: 30),
    TableMission.collect('Get a wild line, 4 in a line and free spins within 40 spins', const [
      'wild',
      'four',
      'free',
    ], rounds: 40),
    TableMission.net('Be 50 chips up after 20 spins', need: 50, rounds: 20),
  ];

  @override
  OddsInfo get odds => OddsInfo(
    sections: [
      for (final lines in MegaModel.lineOptions)
        OddsSection('$lines LINES', [
          OddsRow('ANY LINE PAYS', MegaOdds.anyLineChance(lines), ''),
          OddsRow('FREE SPINS', MegaOdds.freeChance, '${MegaModel.freeSpins} SPINS'),
          for (final (i, pays) in MegaModel.scatterPays.indexed)
            OddsRow(
              '${MegaModel.scattersNeeded + i} GIFTS',
              MegaOdds.scatterChances[MegaModel.scattersNeeded + i],
              'BET x$pays',
            ),
          for (final s in MegaSymbol.paying.reversed)
            for (var n = MegaModel.reels; n >= 3; n--)
              OddsRow('$n ${s.label}', MegaOdds.lineChance(s, n), '${s.pays[n - 3]}/$lines'),
        ], rtp: [for (final bet in BankrollRules.bets) MegaOdds.rtp(lines, bet)].reduce((a, b) => a < b ? a : b)),
    ],
    note:
        'Symbol odds are for one line. 40/9 means 40 ninths of the bet. Line prizes of a spin are added, then rounded '
        'down to whole chips, so RTP changes a little with the bet; the lowest is shown above.\n$_rtpText\n'
        'Free spins pay lines x${MegaModel.freeMultiplier}; gifts do nothing there.',
  );

  static String get _rtpText => MegaModel.lineOptions.map(_rtpLine).join('\n');

  static String _rtpLine(int lines) {
    final each = BankrollRules.bets.map((bet) => (MegaOdds.rtp(lines, bet) * 100).toStringAsFixed(1));
    return '$lines lines, bet ${BankrollRules.bets.join('/')}: ${each.join('/')}%';
  }

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      MegaReelsView(game: this, config: config, onFinish: onFinish);
}
