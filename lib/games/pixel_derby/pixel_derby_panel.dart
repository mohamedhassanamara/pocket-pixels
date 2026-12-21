import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/tiny_digits.dart';
import 'package:pocket_pixels/games/pixel_derby/pixel_derby_logic.dart';
import 'package:pocket_pixels/games/pixel_derby/pixel_derby_sprites.dart';

/// The betting slip (or, with [order] set, the finishing order).
class DerbyPanel extends StatelessWidget {
  const DerbyPanel({
    required this.field,
    required this.type,
    required this.pick,
    required this.bet,
    required this.onPick,
    required this.onType,
    this.order,
    this.paid = 0,
    super.key,
  });

  final DerbyField field;
  final DerbyBet type;

  /// Chosen horse, or -1.
  final int pick;
  final int bet;
  final ValueChanged<int> onPick;
  final ValueChanged<DerbyBet> onType;

  /// The result of the race just run, first to last.
  final List<int>? order;
  final int paid;

  (String, String) get _lines {
    if (order != null) return ('${type.label} on ${field.names[pick]}', paid > 0 ? 'Paid $paid' : 'No win');
    if (pick < 0) return ('Pick a horse', 'Form: practice runs');
    final pct = (field.chance(type, pick) * 100).round();
    return ('${type.rule}: $pct%', '$bet pays back ${field.pays(type, pick, bet)}');
  }

  @override
  Widget build(BuildContext context) {
    final result = order;
    final (first, second) = _lines;
    return Column(
      children: [
        SizedBox(
          height: 12,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 0),
            child: Row(
              children: [
                Expanded(child: PixelText(result == null ? 'HORSE' : 'RESULT', color: pc(P.grey), height: 1)),
                PixelText(result == null ? 'FORM  ${type.label}' : '', color: pc(P.grey), height: 1),
              ],
            ),
          ),
        ),
        for (var i = 0; i < derbyHorses; i++)
          _HorseRow(
            field: field,
            horse: result == null ? i : result[i],
            place: result == null ? null : i + 1,
            type: type,
            selected: (result == null ? i : result[i]) == pick,
            onTap: result == null ? () => onPick(i) : null,
          ),
        const SizedBox(height: 3),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (final t in DerbyBet.values)
              _TypeButton(type: t, selected: t == type, onTap: result == null ? () => onType(t) : null),
          ],
        ),
        const SizedBox(height: 5),
        PixelText(first, maxLines: 1, color: pc(P.sand)),
        PixelText(second, maxLines: 1, color: pc(paid > 0 && result != null ? P.yellow : P.sand)),
      ],
    );
  }
}

class _HorseRow extends StatelessWidget {
  const _HorseRow({
    required this.field,
    required this.horse,
    required this.place,
    required this.type,
    required this.selected,
    required this.onTap,
  });

  final DerbyField field;
  final int horse;
  final int? place;
  final DerbyBet type;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final odds = field.oddsText(type, horse);
    final form = field.form[horse].join('-');
    return Semantics(
      button: place == null,
      selected: selected,
      label: place == null
          ? 'Horse ${horse + 1}, ${field.names[horse]}, form $form, ${type.name} odds $odds'
          : 'Place $place: ${field.names[horse]}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 24,
          child: CustomPaint(
            painter: _RowPainter(horse, selected, place == null ? form : null),
            child: Row(
              children: [
                const SizedBox(width: 18),
                Expanded(child: PixelText(field.names[horse], height: 1, maxLines: 1)),
                PixelText(place == null ? odds : '$place', color: pc(P.yellow), height: 1),
                const SizedBox(width: 5),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RowPainter extends CustomPainter {
  const _RowPainter(this.horse, this.selected, this.form);

  final int horse;
  final bool selected;
  final String? form;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(2, 1, size.width - 4, 22);
    canvas.drawRect(r, pixelPaint(pc(selected ? P.forest : P.ink)));
    if (selected) strokeRectPx(canvas, r, pixelPaint(pc(P.white)));
    const silk = Rect.fromLTWH(5, 7, 9, 9);
    canvas.drawRect(silk, pixelPaint(pc(DerbySprites.silks[horse])));
    TinyDigits.draw(canvas, '${horse + 1}', 9.5, 9, pc(P.navy));
    final f = form;
    if (f != null) TinyDigits.draw(canvas, f, 114, 10, pc(selected ? P.white : P.grey));
  }

  @override
  bool shouldRepaint(_RowPainter old) => old.horse != horse || old.selected != selected || old.form != form;
}

class _TypeButton extends StatelessWidget {
  const _TypeButton({required this.type, required this.selected, required this.onTap});

  final DerbyBet type;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: '${type.label} bet: ${type.rule}',
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 56,
        height: 24,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: pc(selected ? P.forest : P.ink),
          border: Border.all(color: pc(selected ? P.white : P.slate)),
        ),
        child: PixelText(type.label, color: pc(selected ? P.white : P.grey), height: 1),
      ),
    ),
  );
}
