import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';

/// Sprites side by side with an optional caption, for result pop-ups.
class ResultSprites extends StatelessWidget {
  const ResultSprites({required this.sprites, super.key, this.cell = 3, this.columns, this.highlight = const {}});

  final List<Sprite> sprites;
  final double cell;

  /// Breaks into rows of this many.
  final int? columns;

  /// Indices to frame, e.g. the symbols that paid.
  final Set<int> highlight;

  @override
  Widget build(BuildContext context) {
    final perRow = columns ?? sprites.length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var r = 0; r < sprites.length; r += perRow)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = r; i < r + perRow && i < sprites.length; i++)
                Container(
                  padding: const EdgeInsets.all(2),
                  margin: const EdgeInsets.all(1),
                  decoration: BoxDecoration(
                    color: pc(P.navy),
                    border: Border.all(color: pc(highlight.contains(i) ? P.yellow : P.slate), width: 2),
                  ),
                  child: SpriteView(sprites[i], cell: cell),
                ),
            ],
          ),
      ],
    );
  }
}

/// A picture over centred lines of text.
class ResultSummary extends StatelessWidget {
  const ResultSummary({required this.lines, super.key, this.picture});

  final Widget? picture;
  final List<String> lines;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (picture != null) ...[FittedBox(fit: BoxFit.scaleDown, child: picture), const SizedBox(height: 8)],
      for (final l in lines) PixelText(l, align: TextAlign.center, height: 1.7),
    ],
  );
}
