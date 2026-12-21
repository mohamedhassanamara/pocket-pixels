import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/casino/bankroll.dart';
import 'package:pocket_pixels/casino/casino_game.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/dice_duel/dice_duel_logic.dart';
import 'package:pocket_pixels/games/dice_duel/dice_duel_sprites.dart';
import 'package:pocket_pixels/games/dice_duel/dice_duel_view.dart';
import 'package:pocket_pixels/games/game_contract.dart';

class DiceDuelGame extends CasinoGame {
  const DiceDuelGame();

  @override
  String get id => 'dice_duel';
  @override
  String get title => 'Dice Duel';
  @override
  String get tagline => 'Three dice, plenty of ways to call them.';
  @override
  String get howToPlay =>
      'Pick a chip, then tap spots to place bets.\nBet on several spots at once if you like.\n'
      'Roll! A triple makes Small and Big lose.';
  @override
  Sprite get iconSprite => DiceSprites.icon;
  @override
  List<Sprite> get sprites => DiceSprites.all;
  @override
  List<TableMission> get tables => DiceTables.all;

  @override
  OddsInfo get odds {
    double low(Iterable<DiceSpot> spots) => [
      for (final s in spots)
        for (final b in BankrollRules.bets) s.rtp(b),
    ].reduce((a, b) => a < b ? a : b);
    OddsSection section(String title, List<DiceSpot> spots, {String Function(DiceSpot s)? pays}) => OddsSection(title, [
      for (final s in spots) OddsRow(s.label, s.chance, pays?.call(s) ?? 'x${s.pays}'),
    ], rtp: low(spots));
    final single = DiceSpot.singles.first;
    double dice(int n) => DiceRoll.every.where((r) => r.count(1) == n).length / DiceRoll.every.length;
    return OddsInfo(
      sections: [
        section('SMALL 4-10, BIG 11-17', const [
          DiceSpot.small,
          DiceSpot.big,
        ], pays: (_) => BankrollRules.bets.map(DiceSpot.evenPayout).join('/')),
        section('DOUBLES AND TRIPLES', [DiceSpot.anyDouble, DiceSpot.anyTriple, ...DiceSpot.triples]),
        section('EXACT TOTAL', DiceSpot.totals),
        OddsSection('ONE NUMBER', [
          for (var n = 1; n <= 3; n++)
            OddsRow('On $n ${n == 1 ? 'die' : 'dice'}', dice(n), 'x${DiceSpot.singlePays[n - 1]}'),
        ], rtp: single.rtp(10)),
      ],
      note:
          'Small and Big lose on any triple. They pay even money less a fee of 1 chip per started '
          '${DiceSpot.evenFeePer} bet: bets of ${BankrollRules.bets.join(', ')} pay back '
          '${BankrollRules.bets.map(DiceSpot.evenPayout).join(', ')}. '
          'The RTP shown is the lowest of each group. The dice are drawn first, the tumbling only shows them.',
    );
  }

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      DiceDuelView(game: this, config: config, onFinish: onFinish);
}
