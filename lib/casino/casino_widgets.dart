import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/casino/bankroll.dart';
import 'package:pocket_pixels/casino/bankroll_service.dart';
import 'package:pocket_pixels/casino/casino_game.dart';
import 'package:pocket_pixels/casino/casino_rewards.dart';
import 'package:pocket_pixels/casino/result_dialog.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/game_registry.dart';

const Sprite _chipFace = [
  '...xx44x....',
  '..xxx44xxx..',
  '.xxxxxxxxxx.',
  '.xxx4444xxx.',
  '4xx4....4xxx',
  '4xx4....4x44',
  'xxx4....4x44',
  'xxx4....4xxx',
  '.xxx4444xxx.',
  '.xxxxxxxxxx.',
  '..xx44xxxx..',
  '....44xx....',
];

final Map<String, Sprite> _chipCache = {};

/// The 12x12 chip in the player's chosen skin.
Sprite chipSprite(String skinId) => _chipCache.putIfAbsent(skinId, () {
  final skin = CasinoRewards.chip(skinId);
  final main = skin.main.toRadixString(16);
  final edge = skin.edge.toRadixString(16);
  return [for (final row in _chipFace) row.replaceAll('4', edge).replaceAll('x', main)];
});

class TableHeader extends StatelessWidget {
  const TableHeader({
    required this.chips,
    required this.chipSkin,
    required this.mission,
    required this.stats,
    super.key,
  });

  final int chips;
  final String chipSkin;
  final TableMission mission;
  final TableStats stats;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: pc(P.ink),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(4, 2, 4, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SpriteView(chipSprite(chipSkin), cell: 1),
              const SizedBox(width: 3),
              Expanded(child: PixelText('$chips', color: pc(P.sand))),
              PixelText('${stats.rounds}/${mission.rounds}', color: pc(P.grey)),
            ],
          ),
          const SizedBox(height: 2),
          PixelText(mission.goal, color: pc(P.white), maxLines: 2),
        ],
      ),
    ),
  );
}

/// A flat 32 px high button used inside casino tables.
class TableButton extends StatelessWidget {
  const TableButton({required this.label, required this.color, required this.onTap, super.key, this.width});

  final String label;
  final Color color;
  final VoidCallback? onTap;
  final double? width;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    label: label == 'i' ? 'Odds and payouts' : label,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: width,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: onTap == null ? pc(P.ink) : color,
          border: Border.all(color: onTap == null ? pc(P.slate) : pc(P.white)),
        ),
        child: PixelText(label, color: onTap == null ? pc(P.grey) : pc(P.white), maxLines: 1),
      ),
    ),
  );
}

class BetChip extends StatelessWidget {
  const BetChip({required this.value, required this.skin, required this.selected, required this.onTap, super.key});

  final int value;
  final String skin;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: 'Bet $value chips',
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 24,
        height: 44,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SpriteView(chipSprite(skin), cell: 1, opacity: onTap == null && !selected ? 0.4 : 1),
            const SizedBox(height: 2),
            PixelText('$value', color: selected ? pc(P.yellow) : pc(P.grey)),
            Container(width: 18, height: 1, color: selected ? pc(P.yellow) : Colors.transparent),
          ],
        ),
      ),
    ),
  );
}

/// Rebuilds every second while the balance is 0 and refills it once the
/// wait is over.
class RefillCountdown extends StatefulWidget {
  const RefillCountdown({required this.bank, required this.builder, super.key, this.onRefill});

  final BankrollService bank;
  final Widget Function(BuildContext context, Duration wait) builder;
  final VoidCallback? onRefill;

  @override
  State<RefillCountdown> createState() => _RefillCountdownState();
}

class _RefillCountdownState extends State<RefillCountdown> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (widget.bank.checkRefill()) widget.onRefill?.call();
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, widget.bank.refillWait ?? Duration.zero);
}

/// Shown in place of the table when no bet can be placed: the balance is 0,
/// or below the table's lowest bet.
class NoBetPanel extends StatelessWidget {
  const NoBetPanel({required this.bank, required this.onRefill, super.key});

  final BankrollService bank;
  final VoidCallback onRefill;

  @override
  Widget build(BuildContext context) {
    final empty = bank.state.empty;
    Widget text(String s, int color) => PixelText(s, color: pc(color), align: TextAlign.center);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          text(empty ? 'OUT OF CHIPS' : 'NOT ENOUGH CHIPS FOR THIS TABLE', P.yellow),
          const SizedBox(height: 10),
          if (empty)
            RefillCountdown(
              bank: bank,
              onRefill: onRefill,
              builder: (context, wait) => text('Refill in ${formatRefillWait(wait)}', P.white),
            )
          else
            text('The lowest bet here is ${BankrollRules.minBet}. ${lowStakesGames()} take 1-chip bets.', P.grey),
          const SizedBox(height: 14),
          TableButton(
            label: empty ? 'OTHER GAMES' : 'OTHER TABLES',
            color: pc(P.green),
            onTap: () async {
              await leaveCasinoGame(context, bank);
              if (context.mounted) context.go(empty ? '/' : '/category/${GameCategory.casino.name}');
            },
          ),
        ],
      ),
    );
  }

  static String lowStakesGames() =>
      gamesIn(GameCategory.casino).cast<CasinoGame>().where((g) => g.lowStakes).map((g) => g.title).join(' and ');
}

/// The payout tables of [game], with the real odds.
class OddsList extends StatelessWidget {
  const OddsList({required this.game, super.key});

  final CasinoGame game;

  @override
  Widget build(BuildContext context) {
    final odds = game.odds;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final s in odds.sections) ...[
          Row(
            children: [
              Expanded(child: PixelText(s.title, color: pc(P.yellow))),
              PixelText('RTP ${(s.rtp * 100).toStringAsFixed(1)}%', size: 7, color: pc(P.teal)),
            ],
          ),
          const SizedBox(height: 4),
          for (final r in s.rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Expanded(flex: 5, child: PixelText(r.label, size: 7)),
                  Expanded(
                    flex: 4,
                    child: PixelText(r.chanceText, size: 7, color: pc(P.grey), align: TextAlign.right),
                  ),
                  Expanded(
                    flex: 3,
                    child: PixelText(r.pays, size: 7, color: pc(P.green), align: TextAlign.right),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 10),
        ],
        if (odds.note.isNotEmpty) PixelText(odds.note, size: 7, color: pc(P.grey), height: 1.7),
        const SizedBox(height: 8),
        PixelText(
          'RTP is the share of bets paid back on average. Under 100% means the table wins in the long run.',
          size: 7,
          color: pc(P.grey),
          height: 1.7,
        ),
      ],
    );
  }
}

Future<void> showOddsDialog(BuildContext context, CasinoGame game) => showPixelDialog<void>(
  context,
  title: 'ODDS & PAYOUTS',
  body: ConstrainedBox(
    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.55),
    child: SingleChildScrollView(child: OddsList(game: game)),
  ),
  actions: [PixelButton(label: 'OK', onPressed: () => Navigator.of(context).pop())],
);
