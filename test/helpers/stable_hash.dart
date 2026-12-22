/// Mixes numbers, bools and nulls into one key. Unlike `Object.hash`, which has
/// another seed in every run, the same values always give the same key. Search
/// bots need that: otherwise they find another way each time.
int stableHash(Iterable<Object?> values) => values.fold(17, (h, v) {
  final n = switch (v) {
    final int i => i,
    true => 1,
    false => 0,
    null => -7919,
    _ => throw ArgumentError.value(v),
  };
  final m = (h ^ n) * 0x1000000001B3;
  return m ^ (m >>> 29);
});
