import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/casino/casino_table.dart';
import 'package:pocket_pixels/casino/casino_widgets.dart';
import 'package:pocket_pixels/casino/result_summary.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/mega_reels/mega_reels_game.dart';
import 'package:pocket_pixels/games/mega_reels/mega_reels_logic.dart';
import 'package:pocket_pixels/games/mega_reels/mega_reels_painter.dart';
import 'package:pocket_pixels/games/mega_reels/mega_reels_sprites.dart';

class MegaReelsView extends StatefulWidget {
  const MegaReelsView({required this.game, required this.config, required this.onFinish, super.key});

  final MegaReelsGame game;
  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<MegaReelsView> createState() => _MegaReelsViewState();
}

class _MegaReelsViewState extends CasinoTableState<MegaReelsView> {
  @override
  MegaReelsGame get game => widget.game;
  @override
  LevelConfig get config => widget.config;
  @override
  FinishCallback get onFinish => widget.onFinish;
  @override
  String get actionLabel => 'SPIN';

  int _lines = MegaModel.lineOptions.first;
  bool _fast = false;

  MegaRound? _round;

  /// 0 is the paid spin, 1.. are the free spins of [_round].
  int _index = 0;

  /// Resting stops: shows no line and at most one gift.
  List<int> _stops = [0, 4, 8, 12, 16];
  final List<double> _travel = List.filled(MegaModel.reels, 0);
  double _t = 0;
  int _stopped = MegaModel.reels;
  double _hold = 0;
  double _shown = 0; // time since the reels last stopped
  double _preview = 0; // shows the chosen lines after picking them

  static const double _lineTime = 1.1;

  MegaSpin? get _spin {
    final r = _round;
    if (r == null) return null;
    return _index == 0 ? r.base : r.free[_index - 1];
  }

  bool get _moving => _stopped < MegaModel.reels;

  double _stopTime(int reel) {
    if (scope.reduceMotion) return 0.15 + reel * 0.08;
    return _index == 0 ? 0.6 + reel * 0.2 : 0.4 + reel * 0.12;
  }

  @override
  void onAction() {
    if (mission.finished(stats)) return;
    late MegaRound drawn;
    final r = playRound((bet) {
      drawn = MegaModel.draw(rng, lines: _lines, bet: bet);
      return drawn.outcome;
    });
    if (r == null) return;
    _round = drawn;
    _preview = 0;
    _start(0);
    scope.haptic(Haptic.select);
  }

  void _start(int index) {
    _index = index;
    final to = _spin!.stops;
    for (var i = 0; i < MegaModel.reels; i++) {
      var d = (_stops[i] - to[i]) % MegaModel.stops;
      while (d < 10 + 4 * i) {
        d += MegaModel.stops;
      }
      _travel[i] = d.toDouble();
    }
    _t = 0;
    _stopped = 0;
    scope.sfx(Sfx.whoosh);
  }

  @override
  void tick(double dt) {
    super.tick(dt);
    if (_preview > -0.1) _preview -= dt;
    _shown += dt;
    final live = rolling || _preview > -0.1 || (_spin?.wins.length ?? 0) > 1;
    if (rolling) _advance(_fast ? dt * 3 : dt);
    if (live) setState(() {});
  }

  void _advance(double dt) {
    _t += dt;
    if (_moving) {
      while (_moving && _t >= _stopTime(_stopped)) {
        _stopped++;
        scope.sfx(Sfx.tick);
      }
      if (_moving) return;
      final spin = _spin!;
      _stops = spin.stops;
      _shown = 0;
      final more = _index < _round!.free.length;
      if (!more && _index == 0) {
        _hold = 0.15;
      } else if (_index == 0) {
        _hold = scope.reduceMotion ? 1 : 1.6;
        scope
          ..sfx(Sfx.chime3)
          ..haptic(Haptic.medium);
      } else {
        _hold = spin.payout > 0 ? 0.8 : 0.3;
        if (spin.payout > 0) scope.sfx(Sfx.pop);
      }
      return;
    }
    _hold -= dt;
    if (_hold > 0) return;
    if (_index < _round!.free.length) {
      _start(_index + 1);
    } else {
      revealRound();
    }
  }

  /// The strip position of the middle row, falling towards the drawn stop.
  double _position(int reel) {
    if (!rolling || !_moving) return _stops[reel].toDouble();
    final end = _stopTime(reel);
    final to = _spin!.stops[reel].toDouble();
    if (reel < _stopped) return to;
    if (scope.reduceMotion) return _stops[reel].toDouble();
    return to + _travel[reel] * (1 - (_t / end).clamp(0.0, 1.0));
  }

  /// Chips shown so far in this round: every spin that has stopped.
  int get _paidSoFar {
    final r = _round!;
    var sum = _index == 0 && _moving ? 0 : r.base.payout;
    for (var i = 1; i <= _index; i++) {
      if (i < _index || !_moving) sum += r.free[i - 1].payout;
    }
    return sum;
  }

  String get _status {
    final r = _round;
    if (r == null) return '$_lines LINES';
    if (_index > 0 && rolling) return 'FREE SPIN $_index OF ${r.free.length}';
    if (rolling && !_moving && r.free.isNotEmpty) return '${r.free.length} FREE SPINS';
    if (_moving) return '$_lines LINES';
    if (r.free.isNotEmpty) return 'WITH FREE SPINS';
    final n = r.base.wins.length;
    return n == 0 ? 'NO LINE' : (n == 1 ? '1 LINE' : '$n LINES PAY');
  }

  String get _message {
    if (_round == null) return 'READY';
    if (rolling && _index == 0 && _moving) return '';
    return 'PAYS $_paidSoFar';
  }

  void _pickLines(int n) {
    scope.sfx(Sfx.tick);
    setState(() {
      _lines = n;
      _round = null;
      _preview = 1.5;
    });
  }

  @override
  int? get bonusTotal {
    final free = _round?.free ?? const <MegaSpin>[];
    return free.isEmpty ? null : free.fold<int>(0, (a, s) => a + s.payout);
  }

  @override
  Widget buildSummary(BuildContext context, RoundOutcome round) {
    final spin = _round!.base;
    return ResultSummary(
      picture: ResultSprites(
        columns: MegaModel.reels,
        cell: 2,
        sprites: [
          for (var row = 0; row < MegaModel.rows; row++)
            for (var reel = 0; reel < MegaModel.reels; reel++)
              MegaSprites.symbols[MegaModel.at(reel, spin.stops[reel], row).index],
        ],
      ),
      lines: [
        for (final w in spin.wins.take(3)) 'Line ${w.line + 1}: ${w.count} ${w.symbol.label}',
        if (spin.wins.length > 3) '+${spin.wins.length - 3} more lines',
        if (spin.scatters >= MegaModel.scattersNeeded) '${spin.scatters} GIFTS: ${_round!.free.length} free spins',
        if (spin.wins.isEmpty && spin.scatters < MegaModel.scattersNeeded) 'No winning line',
      ],
    );
  }

  @override
  Widget buildTable(BuildContext context) {
    final spin = _spin;
    final resting = spin != null && !_moving;
    final wins = resting ? spin.wins : const <LineWin>[];
    final locked = rolling || mission.finished(stats);
    return Stack(
      children: [
        CustomPaint(
          size: const Size(180, CasinoTableState.tableHeight),
          painter: MegaPainter(
            positions: [for (var i = 0; i < MegaModel.reels; i++) _position(i)],
            win: wins.isEmpty ? null : wins[(_shown / _lineTime).floor() % wins.length],
            showGifts: resting && _index == 0 && spin.scatters >= MegaModel.scattersNeeded,
            previewLines: _preview > 0 && !rolling ? _lines : 0,
            free: rolling && _index > 0,
          ),
        ),
        Positioned(left: 4, top: 10, child: PixelText('LINES', color: pc(P.grey))),
        for (final (i, n) in MegaModel.lineOptions.indexed)
          Positioned(
            left: 50 + i * 43,
            top: 2,
            width: 40,
            height: 24,
            child: Semantics(
              button: true,
              selected: n == _lines,
              label: '$n lines',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: locked ? null : () => _pickLines(n),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: pc(n == _lines ? P.blue : P.ink),
                    border: Border.all(color: pc(n == _lines ? P.white : P.slate)),
                  ),
                  child: PixelText('$n', color: pc(n == _lines ? P.white : P.grey)),
                ),
              ),
            ),
          ),
        Positioned(
          left: 0,
          right: 0,
          top: 137,
          child: PixelText(
            _status,
            color: pc(rolling && _index > 0 ? P.pink : P.grey),
            align: TextAlign.center,
            maxLines: 1,
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 149,
          child: PixelText(
            _message,
            // Getting back less than the bet is not shown as a win.
            color: pc(_round != null && _message.isNotEmpty && _paidSoFar > _round!.outcome.bet ? P.yellow : P.white),
            align: TextAlign.center,
            maxLines: 1,
          ),
        ),
        Positioned(left: 28, top: 167, child: PixelText('FITS ANY SYMBOL', color: pc(P.grey))),
        Positioned(left: 28, top: 182, child: PixelText('3+: ${MegaModel.freeSpins} FREE SPINS', color: pc(P.grey))),
        Positioned(
          left: 4,
          right: 4,
          top: 198,
          child: TableButton(
            label: _fast ? 'SPEED: FAST' : 'SPEED: NORMAL',
            color: pc(_fast ? P.teal : P.slate),
            onTap: () {
              scope.sfx(Sfx.tick);
              setState(() => _fast = !_fast);
            },
          ),
        ),
      ],
    );
  }
}
