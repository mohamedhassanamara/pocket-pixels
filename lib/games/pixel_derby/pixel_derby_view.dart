import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/casino/casino_game.dart';
import 'package:pocket_pixels/casino/casino_table.dart';
import 'package:pocket_pixels/casino/casino_widgets.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/pixel_derby/pixel_derby_flame.dart';
import 'package:pocket_pixels/games/pixel_derby/pixel_derby_logic.dart';
import 'package:pocket_pixels/games/pixel_derby/pixel_derby_motion.dart';
import 'package:pocket_pixels/games/pixel_derby/pixel_derby_panel.dart';
import 'package:pocket_pixels/games/pixel_derby/pixel_derby_sprites.dart';
import 'package:pocket_pixels/games/shared/game_scope.dart';

class PixelDerbyView extends StatefulWidget {
  const PixelDerbyView({required this.game, required this.config, required this.onFinish, super.key});

  final CasinoGame game;
  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<PixelDerbyView> createState() => PixelDerbyViewState();
}

@visibleForTesting
class PixelDerbyViewState extends CasinoTableState<PixelDerbyView> {
  late DerbyField field = DerbyField.generate(rng);
  final ValueNotifier<String> _talk = ValueNotifier('');
  ValueListenable<bool>? _paused;

  DerbyBet type = DerbyBet.win;
  int pick = -1;

  /// The running race, if any.
  DerbyFlame? race;

  /// Finishing order of the race just run, until the next field comes up.
  List<int>? result;
  RoundOutcome? _round;

  @override
  CasinoGame get game => widget.game;
  @override
  LevelConfig get config => widget.config;
  @override
  FinishCallback get onFinish => widget.onFinish;
  @override
  String get actionLabel => result == null ? 'RACE' : 'NEXT';
  @override
  bool get canAct => pick >= 0;
  @override
  Map<String, num> get extraStats => stats.tag('won_outsider') > 0 ? const {'derbyOutsider': 1} : const {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final paused = GameScope.of(context).paused;
    if (!identical(paused, _paused)) {
      _paused?.removeListener(_onPaused);
      _paused = paused..addListener(_onPaused);
    }
  }

  void _onPaused() => _paused!.value ? race?.pauseEngine() : race?.resumeEngine();

  @override
  void onAction() {
    if (result != null) {
      scope.sfx(Sfx.tap);
      setState(() {
        field = DerbyField.generate(rng);
        result = null;
        pick = -1;
      });
      return;
    }
    var order = const <int>[];
    final round = playRound((bet) => field.outcome(type, pick, bet, order = field.drawOrder(rng)));
    if (round == null) return;
    _round = round;
    scope.sfx(Sfx.whoosh);
    // Surges and gaps get their own generator, drawn after the result.
    final motion = DerbyMotion(order, SeededRng(rng.nextInt(1 << 30)));
    race = DerbyFlame(
      motion: motion,
      pick: pick,
      reduceMotion: scope.reduceMotion,
      onMark: (mark) {
        _talk.value = DerbyTalk.line(mark, field.names, motion.standing);
        if (mark > 0) scope.sfx(mark == DerbyTalk.marks.length - 1 ? Sfx.chime3 : Sfx.tick);
      },
      onDone: _raceOver,
    );
  }

  @override
  void onPlayAgain() {
    // The next race has a new field, so the player picks a horse first.
    onAction();
  }

  @override
  Widget buildSummary(BuildContext context, RoundOutcome round) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final (place, h) in result!.indexed)
        Container(
          color: h == pick ? pc(P.forest) : null,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: Row(
            children: [
              SizedBox(width: 24, child: PixelText('${place + 1}.', color: pc(P.grey))),
              SpriteView(DerbySprites.horses[h].first, cell: 1),
              const SizedBox(width: 8),
              Expanded(child: PixelText(field.names[h], color: pc(h == pick ? P.yellow : P.white))),
            ],
          ),
        ),
      const SizedBox(height: 6),
      PixelText('${field.names[pick]} to ${type.rule.toLowerCase()}', align: TextAlign.center, height: 1.6),
    ],
  );

  void _raceOver() {
    if (!mounted) return;
    result = race!.motion.order;
    race = null;
    revealRound();
  }

  @override
  void dispose() {
    _paused?.removeListener(_onPaused);
    _talk.dispose();
    super.dispose();
  }

  void _toggleSpeed(DerbyFlame r) {
    scope.sfx(Sfx.tick);
    setState(() => r.fast = !r.fast);
  }

  @override
  Widget buildTable(BuildContext context) {
    final r = race;
    if (r == null) {
      return DerbyPanel(
        field: field,
        type: type,
        pick: pick,
        bet: bet,
        order: result,
        paid: _round?.payout ?? 0,
        onPick: (h) {
          scope.sfx(Sfx.tick);
          setState(() => pick = h);
        },
        onType: (t) {
          scope.sfx(Sfx.tick);
          setState(() => type = t);
        },
      );
    }
    return Column(
      children: [
        SizedBox(
          width: DerbyFlame.width,
          height: DerbyFlame.height,
          child: GameWidget(key: ObjectKey(r), game: r),
        ),
        Expanded(
          child: Row(
            children: [
              const SizedBox(width: 4),
              Expanded(
                child: ValueListenableBuilder<String>(
                  valueListenable: _talk,
                  builder: (context, line, _) => PixelText(line, maxLines: 3),
                ),
              ),
              TableButton(
                label: r.fast ? '1x' : '${DerbyFlame.fastRate.toInt()}x',
                width: 32,
                color: pc(P.slate),
                onTap: () => _toggleSpeed(r),
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ],
    );
  }
}
