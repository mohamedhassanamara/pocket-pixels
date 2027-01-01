import 'package:pocket_pixels/core/rng/seeded_rng.dart';

/// The order in which the easy and hard trials of a level come. The mix stays
/// the same, so the difficulty does too, but the level feels different.
enum Rhythm {
  /// No pattern at all.
  mixed,

  /// Streaks of a kind that break off without warning.
  streaks,

  /// Quiet at first, dense at the end.
  build,

  /// Hard from the start, then it lets go.
  ease;

  /// [items] come in groups, the easy ones first.
  List<T> arrange<T>(SeededRng rng, List<T> items) {
    switch (this) {
      case mixed:
        final out = [...items];
        rng.shuffle(out);
        return out;
      case streaks:
        final runs = <List<T>>[];
        for (var i = 0; i < items.length;) {
          var n = rng.range(2, 4);
          final run = <T>[];
          while (n-- > 0 && i < items.length && (run.isEmpty || run.last == items[i])) {
            run.add(items[i++]);
          }
          runs.add(run);
        }
        rng.shuffle(runs);
        return [for (final r in runs) ...r];
      case build || ease:
        final keyed = [
          for (final (i, item) in items.indexed) (item: item, key: i / items.length + rng.nextDouble() * 0.8),
        ]..sort((a, b) => a.key.compareTo(b.key));
        final out = [for (final k in keyed) k.item];
        return this == build ? out : out.reversed.toList();
    }
  }
}
