import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/casino/bankroll.dart';
import 'package:pocket_pixels/casino/casino_game.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/matchday/matchday_logic.dart';
import 'package:pocket_pixels/games/matchday/matchday_sprites.dart';
import 'package:pocket_pixels/games/matchday/matchday_view.dart';

class MatchdayGame extends CasinoGame {
  const MatchdayGame();

  @override
  String get id => 'matchday';
  @override
  String get title => 'Matchday';
  @override
  String get tagline => 'Three made-up matches, called by you.';
  @override
  String get howToPlay =>
      'Tap results, goals or scores to bet on each match.\n'
      'Arrows: over or under 2.5 goals. Two balls: both teams score.\n'
      'Kick off, then watch or skip to the result.';
  @override
  Sprite get iconSprite => MatchdaySprites.icon;
  @override
  List<Sprite> get sprites => MatchdaySprites.all;
  @override
  List<TableMission> get tables => MatchdayTables.all;

  /// An example match, priced exactly like the ones in play.
  static final Fixture example = Fixture.generate(0, 1, SeededRng(7));

  @override
  OddsInfo get odds {
    final f = example;
    OddsSection section(String title, List<Pick> picks) => OddsSection(
      title,
      [for (final p in picks) OddsRow(p.label, f.chance(p), 'x${f.oddsText(p)}')],
      rtp: [
        for (final p in picks)
          for (final b in BankrollRules.bets) f.rtp(p, b),
      ].reduce((a, b) => a < b ? a : b),
    );
    return OddsInfo(
      sections: [
        section('RESULT', Pick.result),
        section('GOALS', Pick.goals),
        section('BOTH SCORE', Pick.both),
        section('EXACT SCORE', Pick.scores),
      ],
      note:
          'Example: ${f.homeTeam.name} at home to ${f.awayTeam.name}. Every match has its own odds, shown on each bet. '
          'Attack, defence, form and home side give the average goals of each team, and the chance of every score '
          'follows from that. Each bet then pays back 90 to 97% on average. Half chips are rounded down. The score is drawn at kick-off, '
          'the match on screen only shows it.',
    );
  }

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      MatchdayView(game: this, config: config, onFinish: onFinish);
}
