import 'dart:math' as math;

/// Deterministic RNG for level generation.
class SeededRng {
  SeededRng(this.seed) : _r = math.Random(seed);

  final int seed;
  final math.Random _r;

  int nextInt(int max) => _r.nextInt(max);
  int range(int min, int maxInclusive) => min + _r.nextInt(maxInclusive - min + 1);
  double nextDouble() => _r.nextDouble();
  bool chance(double p) => _r.nextDouble() < p;
  T pick<T>(List<T> items) => items[_r.nextInt(items.length)];

  void shuffle<T>(List<T> items) {
    for (var i = items.length - 1; i > 0; i--) {
      final j = _r.nextInt(i + 1);
      final t = items[i];
      items[i] = items[j];
      items[j] = t;
    }
  }

  List<T> sample<T>(List<T> items, int n) {
    final copy = [...items];
    shuffle(copy);
    return copy.take(n).toList();
  }

  /// Seed derived from a game id and level index; stable across runs.
  static int levelSeed(String gameId, int level) => keySeed(gameId, '$level');

  /// The same for any level key.
  static int keySeed(String gameId, String key) {
    var h = 0x811C9DC5;
    for (final c in '$gameId#$key'.codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0x7FFFFFFF;
    }
    return h;
  }
}
