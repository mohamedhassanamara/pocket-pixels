import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/core/pixel/tiny_digits.dart';
import 'package:pocket_pixels/games/matchday/matchday_logic.dart';
import 'package:pocket_pixels/games/matchday/matchday_sim.dart';
import 'package:pocket_pixels/games/matchday/matchday_teams.dart';

final Paint _fill = pixelPaint();

void _rect(Canvas c, double x, double y, double w, double h, int color) =>
    c.drawRect(Rect.fromLTWH(x, y, w, h), _fill..color = pc(color));

/// The pitch from above, with both teams and the ball.
class PitchPainter extends CustomPainter {
  PitchPainter({required this.film, required this.t, required this.fixture, required this.still});

  final MatchFilm film;
  final double t;
  final Fixture fixture;

  /// Reduce motion: no running legs or celebration hops.
  final bool still;

  @override
  void paint(Canvas canvas, Size size) {
    _rect(canvas, 0, 0, 180, 118, P.forest);
    canvas.translate(4, 3);
    for (var i = 0; i < 8; i += 2) {
      canvas.drawRect(
        Rect.fromLTWH(i * 21.5, 0, 21.5, MatchFilm.height),
        _fill..color = Color.lerp(pc(P.forest), pc(P.green), 0.18)!,
      );
    }
    // Lines.
    final line = pixelPaint(pc(P.white).withValues(alpha: 0.7));
    strokeRectPx(canvas, const Rect.fromLTWH(0, 0, MatchFilm.width, MatchFilm.height), line);
    canvas.drawRect(const Rect.fromLTWH(85, 0, 1, MatchFilm.height), line);
    strokeRectPx(canvas, const Rect.fromLTWH(74, 44, 24, 24), line);
    strokeRectPx(canvas, const Rect.fromLTWH(0, 32, 20, 48), line);
    strokeRectPx(canvas, const Rect.fromLTWH(152, 32, 20, 48), line);
    // Goals.
    _rect(canvas, -3, 46, 3, 20, P.white);
    _rect(canvas, 172, 46, 3, 20, P.white);

    final teams = [fixture.homeTeam, fixture.awayTeam];
    final clash = teams[0].kit == teams[1].kit;
    final party = !still && film.celebratingAt(t);
    final event = film.eventAt(t);
    for (var side = 0; side < 2; side++) {
      final kit = side == 1 && clash ? teams[1].trim : teams[side].kit;
      final trim = side == 1 && clash ? teams[1].kit : teams[side].trim;
      for (var i = 0; i < MatchFilm.players; i++) {
        final (px, py) = film.playerAt(side, i, t);
        final hop = party && event?.side == side ? ((t * 8 + i).floor().isEven ? 2.0 : 0.0) : 0.0;
        _player(canvas, px.roundToDouble() - 2, py.roundToDouble() - 4 - hop, i == 0 ? P.sand : kit, trim, i);
      }
    }
    final (bx, by) = film.ballAt(t);
    _rect(canvas, bx.roundToDouble() - 1, by.roundToDouble() + 1, 3, 1, P.navy);
    _rect(canvas, bx.roundToDouble() - 1, by.roundToDouble() - 1, 2, 2, P.white);
  }

  void _player(Canvas c, double x, double y, int kit, int trim, int i) {
    _rect(c, x, y + 8, 5, 1, P.navy);
    _rect(c, x + 1, y, 3, 2, i.isEven ? P.brown : P.navy);
    _rect(c, x + 1, y + 2, 3, 1, i % 3 == 0 ? P.brown : P.sand);
    _rect(c, x, y + 3, 5, 3, kit);
    _rect(c, x + 2, y + 3, 1, 3, trim);
    final step = !still && (t * 7 + i).floor().isEven;
    _rect(c, x + (step ? 0 : 1), y + 6, 1, 2, P.white);
    _rect(c, x + (step ? 4 : 3), y + 6, 1, 2, P.white);
  }

  @override
  bool shouldRepaint(PitchPainter old) => true;
}

/// Attack and defence as five blocks each, form as an arrow count.
class RatingPainter extends CustomPainter {
  const RatingPainter(this.team, this.form);

  final Team team;
  final int form;

  static const Sprite _sword = ['....4', '...4.', '4.4..', '.4...', '4.4..'];
  static const Sprite _shield = ['44444', '44444', '44444', '.444.', '..4..'];
  static const Sprite _up = ['..4..', '.444.', '44444'];
  static const Sprite _down = ['44444', '.444.', '..4..'];

  @override
  void paint(Canvas canvas, Size size) {
    void bar(double y, Sprite icon, int value, int color) {
      drawTinted(canvas, icon, 12, y, pc(P.white));
      for (var i = 0; i < 5; i++) {
        _rect(canvas, 20.0 + i * 6, y, 5, 5, i < value ? color : P.slate);
      }
    }

    bar(0, _sword, team.attack, P.orange);
    bar(8, _shield, team.defence, P.teal);
    if (form == 0) {
      _rect(canvas, 57, 6, 8, 1, P.grey);
    }
    for (var i = 0; i < form.abs(); i++) {
      drawTinted(canvas, form > 0 ? _up : _down, 58, 2.0 + i * 5, pc(form > 0 ? P.green : P.red));
    }
  }

  @override
  bool shouldRepaint(RatingPainter old) => old.team != team || old.form != form;
}

/// One bet: what it is on top, the odds (or the chips on it) below.
class PickPainter extends CustomPainter {
  const PickPainter(this.pick, this.odds, this.placed);

  final Pick pick;
  final String odds;
  final int? placed;

  static const _glyphs = <Market, Sprite>{
    Market.home: [
      '4.4.444.4...4.444',
      '4.4.4.4.44.44.4..',
      '444.4.4.4.4.4.44.',
      '4.4.4.4.4...4.4..',
      '4.4.444.4...4.444',
    ],
    Market.draw: [
      '44..444..4..4...4',
      '4.4.4.4.4.4.4...4',
      '4.4.44..444.4.4.4',
      '4.4.4.4.4.4.44.44',
      '44..4.4.4.4.4...4',
    ],
    Market.away: [
      '.4..4...4..4..4.4',
      '4.4.4...4.4.4.4.4',
      '444.4.4.4.444..4.',
      '4.4.44.44.4.4..4.',
      '4.4.4...4.4.4..4.',
    ],
    Market.over: ['..4..', '.444.', '44444', '..4..', '..4..'],
    Market.under: ['..4..', '..4..', '44444', '.444.', '..4..'],
  };

  static const Sprite _ball = ['.444.', '4.4.4', '44444', '4.4.4', '.444.'];
  static const Sprite _cross = ['4...4', '.4.4.', '..4..', '.4.4.', '4...4'];

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(1, 1, size.width - 2, size.height - 2);
    final on = placed != null;
    canvas.drawRect(r, pixelPaint(pc(on ? P.slate : P.ink)));
    strokeRectPx(canvas, r, pixelPaint(pc(on ? P.yellow : P.slate)));
    final cx = (size.width / 2).floorToDouble();
    final white = pc(P.white);
    switch (pick.market) {
      case Market.home || Market.draw || Market.away:
        final g = _glyphs[pick.market]!;
        drawTinted(canvas, g, (cx - g.spriteWidth / 2).floorToDouble(), 5, white);
      case Market.over || Market.under:
        drawTinted(canvas, _glyphs[pick.market]!, cx - 11, 5, white);
        TinyDigits.draw(canvas, '2.5', cx + 5, 5, white);
      case Market.bothYes || Market.bothNo:
        final second = pick.market == Market.bothYes ? _ball : _cross;
        drawTinted(canvas, _ball, cx - 7, 5, white);
        drawTinted(canvas, second, cx + 2, 5, pc(second == _ball ? P.white : P.red));
      case Market.score:
        TinyDigits.draw(canvas, '${pick.h}-${pick.a}', cx, 5, white);
    }
    if (on) {
      _rect(canvas, cx - 7, size.height - 12, 14, 9, P.yellow);
      TinyDigits.draw(canvas, '$placed', cx, size.height - 10, pc(P.navy));
    } else {
      TinyDigits.draw(canvas, odds, cx, size.height - 10, pc(P.sand));
    }
  }

  @override
  bool shouldRepaint(PickPainter old) => old.odds != odds || old.placed != placed || old.pick != pick;
}
