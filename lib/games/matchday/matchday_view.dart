import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/casino/casino_game.dart';
import 'package:pocket_pixels/casino/casino_table.dart';
import 'package:pocket_pixels/casino/casino_widgets.dart';
import 'package:pocket_pixels/casino/result_dialog.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/matchday/matchday_logic.dart';
import 'package:pocket_pixels/games/matchday/matchday_painter.dart';
import 'package:pocket_pixels/games/matchday/matchday_sim.dart';
import 'package:pocket_pixels/games/matchday/matchday_sprites.dart';
import 'package:pocket_pixels/games/matchday/matchday_teams.dart';

class MatchdayView extends StatefulWidget {
  const MatchdayView({required this.game, required this.config, required this.onFinish, super.key});

  final CasinoGame game;
  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<MatchdayView> createState() => MatchdayViewState();
}

@visibleForTesting
class MatchdayViewState extends CasinoTableState<MatchdayView> {
  late MatchCard card = MatchCard.generate(rng);

  /// Chips by match and pick.
  final Map<(int, Pick), int> bets = {};

  /// The match being bet on.
  int tab = 0;

  /// Final scores of the running or last round.
  List<(int, int)> scores = const [];
  List<MatchFilm> films = const [];

  /// The match on screen while a round runs.
  int showing = 0;
  double _t = 0;
  double _hold = 0;
  int _seen = 0;

  @override
  CasinoGame get game => widget.game;
  @override
  LevelConfig get config => widget.config;
  @override
  FinishCallback get onFinish => widget.onFinish;
  @override
  String get actionLabel => 'KICK OFF';

  int get stake => bets.values.fold(0, (a, b) => a + b);
  @override
  int get nextStake => stake;
  @override
  bool get canAct => stake > 0 && stake <= shownChips;

  void tapPick(Pick p) {
    if (busy) return;
    final key = (tab, p);
    if (bets.remove(key) == null) {
      if (stake + bet > shownChips) {
        scope.sfx(Sfx.bump);
        return;
      }
      bets[key] = bet;
    }
    scope.sfx(Sfx.tick);
    setState(() {});
  }

  @override
  void onAction() {
    final r = playRound((_) => card.settle(bets, scores = card.drawScores(rng)), stake: stake);
    if (r == null) return;
    // Everything on the pitch comes from its own generator, drawn afterwards.
    final show = SeededRng(rng.nextInt(1 << 30));
    films = [for (final (h, a) in scores) MatchFilm(h, a, show)];
    showing = 0;
    _startMatch();
  }

  void _startMatch() {
    _t = 0;
    _hold = 1.2;
    _seen = 0;
    scope
      ..sfx(Sfx.chime3)
      ..haptic(Haptic.light);
  }

  @override
  void tick(double dt) {
    super.tick(dt);
    if (!rolling) return;
    if (_t < MatchFilm.duration) {
      _t += dt;
      final film = films[showing];
      final seen = film.events.where((e) => MatchFilm.timeOf(e.minute) <= _t).length;
      if (seen > _seen) {
        _seen = seen;
        final goal = film.events[seen - 1].goal;
        scope
          ..sfx(goal ? Sfx.success : Sfx.bump)
          ..haptic(goal ? Haptic.medium : Haptic.light);
        if (goal) shake(1);
      }
    } else {
      _t = MatchFilm.duration;
      _hold -= dt;
      if (_hold <= 0) {
        if (showing < films.length - 1) {
          showing++;
          _startMatch();
        } else {
          _end();
        }
      }
    }
    setState(() {});
  }

  /// Jumps to the final scores of all matches.
  void skip() {
    if (!rolling) return;
    showing = films.length - 1;
    _t = MatchFilm.duration;
    _end();
  }

  void _end() {
    for (final (m, (h, a)) in scores.indexed) {
      SeasonTable.instance.add(card.fixtures[m].home, card.fixtures[m].away, h, a);
    }
    revealRound();
  }

  /// A new card follows every round. PLAY AGAIN keeps the same picks on it,
  /// but does not kick off: the new odds should be seen first.
  @override
  void onRoundClosed(ResultChoice? choice) {
    setState(() {
      card = MatchCard.generate(rng);
      films = const [];
      tab = 0;
      if (choice != ResultChoice.again) bets.clear();
    });
  }

  @override
  void onPlayAgain() {}

  @override
  Widget buildSummary(BuildContext context, RoundOutcome round) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final (m, f) in card.fixtures.indexed) ...[
        Row(
          children: [
            SpriteView(MatchdaySprites.crests[f.home], cell: 1.5),
            const SizedBox(width: 6),
            Expanded(child: PixelText(f.homeTeam.name, size: 7)),
            PixelText('${scores[m].$1}-${scores[m].$2}', size: 10, color: pc(P.yellow)),
            Expanded(child: PixelText(f.awayTeam.name, size: 7, align: TextAlign.right)),
            const SizedBox(width: 6),
            SpriteView(MatchdaySprites.crests[f.away], cell: 1.5),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 6),
          child: PixelText(goalList(m), size: 6, color: pc(P.grey), align: TextAlign.center),
        ),
      ],
    ],
  );

  /// `FOX 12' 40'  OWL 77'`.
  String goalList(int m) {
    final f = card.fixtures[m];
    final parts = [
      for (final (side, team) in [f.homeTeam, f.awayTeam].indexed)
        if (films[m].events.any((e) => e.goal && e.side == side))
          '${team.code} ${films[m].events.where((e) => e.goal && e.side == side).map((e) => "${e.minute}'").join(' ')}',
    ];
    return parts.isEmpty ? 'No goals' : parts.join('  ');
  }

  String get _ticker {
    final f = card.fixtures[showing];
    final film = films[showing];
    if (_t >= MatchFilm.duration) return "90' FULL TIME";
    final e = film.eventAt(_t);
    if (e == null) return 'Kick-off!';
    final team = e.side == 0 ? f.homeTeam : f.awayTeam;
    final keeper = e.side == 0 ? f.awayTeam : f.homeTeam;
    if (!e.goal) return "${e.minute}' Good save by ${keeper.name}";
    final at = MatchFilm.timeOf(e.minute);
    return "${e.minute}' GOAL! ${team.name} ${film.goalsAt(at, 0)}–${film.goalsAt(at, 1)}";
  }

  @override
  Widget buildTable(BuildContext context) => films.isEmpty ? _betting() : _match();

  Widget _match() {
    final f = card.fixtures[showing];
    final film = films[showing];
    return Column(
      children: [
        SizedBox(
          height: 34,
          child: Row(
            children: [
              const SizedBox(width: 4),
              SpriteView(MatchdaySprites.crests[f.home], cell: 1),
              Expanded(child: PixelText(f.homeTeam.code, align: TextAlign.center)),
              PixelText('${film.goalsAt(_t, 0)}-${film.goalsAt(_t, 1)}', size: 16, color: pc(P.yellow)),
              Expanded(child: PixelText(f.awayTeam.code, align: TextAlign.center)),
              SpriteView(MatchdaySprites.crests[f.away], cell: 1),
              const SizedBox(width: 4),
            ],
          ),
        ),
        Transform.translate(
          offset: shakeOffset,
          child: CustomPaint(
            size: const Size(180, 118),
            painter: PitchPainter(film: film, t: _t, fixture: f, still: scope.reduceMotion),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            const SizedBox(width: 4),
            PixelText("${film.minuteAt(_t)}'", color: pc(P.sand)),
            const Spacer(),
            PixelText('MATCH ${showing + 1} OF ${films.length}', color: pc(P.grey)),
            const SizedBox(width: 4),
          ],
        ),
        SizedBox(
          height: 28,
          child: Center(child: PixelText(_ticker, maxLines: 2, height: 1.3, align: TextAlign.center)),
        ),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: TableButton(label: 'SKIP TO RESULT', color: pc(P.slate), onTap: rolling ? skip : null),
        ),
      ],
    );
  }

  Widget _betting() {
    final f = card.fixtures[tab];
    Widget row(List<Pick> picks) => Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [for (final p in picks) _pick(f, p, 180 ~/ picks.length)],
    );
    return Column(
      children: [
        Row(children: [for (var m = 0; m < MatchCard.matches; m++) _tab(m)]),
        SizedBox(
          height: 46,
          child: Row(
            children: [
              Expanded(child: _team(f.home, f.homeForm)),
              PixelText('v', color: pc(P.grey)),
              Expanded(child: _team(f.away, f.awayForm)),
            ],
          ),
        ),
        row(Pick.result),
        row([...Pick.goals, ...Pick.both]),
        row(Pick.scores.sublist(0, 6)),
        row(Pick.scores.sublist(6)),
        const Spacer(),
        Row(
          children: [
            const SizedBox(width: 4),
            Expanded(
              child: PixelText(
                stake == 0 ? 'Tap to bet' : 'Bets $stake',
                color: pc(stake > shownChips ? P.red : P.sand),
                maxLines: 1,
              ),
            ),
            TableButton(label: 'SEASON', color: pc(P.slate), width: 54, onTap: _showSeason),
            const SizedBox(width: 2),
            TableButton(
              label: 'CLEAR',
              color: pc(P.slate),
              width: 46,
              onTap: bets.isEmpty
                  ? null
                  : () {
                      scope.sfx(Sfx.tick);
                      setState(bets.clear);
                    },
            ),
            const SizedBox(width: 2),
          ],
        ),
      ],
    );
  }

  Widget _tab(int m) {
    final f = card.fixtures[m];
    final on = m == tab;
    final placed = bets.keys.any((k) => k.$1 == m);
    return Semantics(
      button: true,
      selected: on,
      label: 'Match ${m + 1}, ${f.homeTeam.name} against ${f.awayTeam.name}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          scope.sfx(Sfx.tick);
          setState(() => tab = m);
        },
        child: Container(
          width: 60,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: pc(on ? P.slate : P.ink),
            border: Border.all(color: pc(placed ? P.yellow : (on ? P.white : P.slate))),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SpriteView(MatchdaySprites.crests[f.home], cell: 1),
              const SizedBox(width: 10),
              SpriteView(MatchdaySprites.crests[f.away], cell: 1),
            ],
          ),
        ),
      ),
    );
  }

  Widget _team(int team, int form) {
    final t = kTeams[team];
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        PixelText(t.name, size: 7, maxLines: 1),
        const SizedBox(height: 3),
        Semantics(
          label: 'Attack ${t.attack}, defence ${t.defence}, form $form',
          child: CustomPaint(size: const Size(80, 22), painter: RatingPainter(t, form)),
        ),
      ],
    );
  }

  Widget _pick(Fixture f, Pick p, int width) {
    final placed = bets[(tab, p)];
    return Semantics(
      button: true,
      selected: placed != null,
      label: '${p.label}, odds ${f.oddsText(p)}${placed == null ? '' : ', $placed bet'}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => tapPick(p),
        child: CustomPaint(size: Size(width.toDouble(), 25), painter: PickPainter(p, f.oddsText(p), placed)),
      ),
    );
  }

  void _showSeason() {
    final s = SeasonTable.instance;
    unawaited(
      showPixelDialog<void>(
        context,
        title: 'SEASON',
        body: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.5),
          child: SingleChildScrollView(
            child: Column(
              children: [
                for (final (place, i) in s.ranking.indexed)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        SizedBox(width: 24, child: PixelText('${place + 1}', size: 7, color: pc(P.grey))),
                        SpriteView(MatchdaySprites.crests[i], cell: 1.5),
                        const SizedBox(width: 8),
                        Expanded(child: PixelText(kTeams[i].name, size: 7)),
                        PixelText('${s.played[i]} played', size: 6, color: pc(P.grey)),
                        SizedBox(
                          width: 32,
                          child: PixelText('${s.points[i]}', color: pc(P.yellow), align: TextAlign.right),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 6),
                PixelText(
                  'Results since the app was opened. For fun only: they do not change any odds.',
                  size: 6,
                  color: pc(P.grey),
                  height: 1.6,
                ),
              ],
            ),
          ),
        ),
        actions: [PixelButton(label: 'OK', onPressed: () => Navigator.of(context).pop())],
      ),
    );
  }
}
