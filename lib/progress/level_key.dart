/// Ways to play a level. Each keeps its own results.
enum LevelMode {
  normal('n'),
  hard('h'),

  /// Index is the date, `yyyymmdd`.
  daily('d'),
  endless('e'),

  /// One round of a Weekly Gauntlet; its result belongs to the run.
  gauntlet('g'),

  /// Hand-made levels of the first version: "Classic" and "Gallery".
  classic('c'),

  /// Adventure.
  master('m'),
  trial('t'),
  challenge('x');

  LevelMode(this.code);

  final String code;

  static final Map<String, LevelMode> _byCode = {for (final m in values) m.code: m};
}

/// Where a result is kept: the mode and a number, written like `n12`.
extension type const LevelKey(String value) {
  LevelKey.of(LevelMode mode, int index) : value = '${mode.code}$index';

  LevelMode? get mode => value.isEmpty ? null : LevelMode._byCode[value[0]];
  int? get index => value.isEmpty ? null : int.tryParse(value.substring(1));
}
