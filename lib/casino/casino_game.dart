import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// One line of a payout table. [chance] is the real probability per round.
class OddsRow {
  const OddsRow(this.label, this.chance, this.pays);

  final String label;
  final double chance;
  final String pays;

  String get chanceText {
    if (chance <= 0) return '0%';
    final pct = chance * 100;
    final digits = pct >= 10 ? 0 : (pct >= 1 ? 1 : 2);
    return chance >= 0.1 ? '${pct.toStringAsFixed(digits)}%' : '1 in ${(1 / chance).round()}';
  }
}

/// A group of odds, e.g. one risk level or one card theme.
class OddsSection {
  const OddsSection(this.title, this.rows, {required this.rtp});

  final String title;
  final List<OddsRow> rows;

  /// Expected share of the bet paid back, computed from the game's own model.
  final double rtp;
}

class OddsInfo {
  const OddsInfo({required this.sections, this.note = ''});

  final List<OddsSection> sections;
  final String note;
}

/// A casino game: 6 tables instead of 30 levels, plus published odds.
abstract class CasinoGame extends MiniGame {
  const CasinoGame();

  @override
  GameCategory get category => GameCategory.casino;
  @override
  int get levelCount => tables.length;

  /// Takes 1-chip bets from players with fewer than 10 chips. Only for games
  /// that pay whole multiples of any bet.
  bool get lowStakes => false;

  /// Exactly six, in unlock order.
  List<TableMission> get tables;

  /// Built from the same numbers the game draws from.
  OddsInfo get odds;
}
