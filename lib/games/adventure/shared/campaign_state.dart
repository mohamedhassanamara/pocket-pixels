/// What a campaign saves beyond the normal level records. Stages 0-29 of an
/// Adventure game are ordinary levels, so stars, XP, awards, stats and Daily
/// Mix treat them like any other game.
class CampaignState {
  CampaignState({
    Map<int, int>? goals,
    Map<int, int>? secrets,
    this.introSeen = false,
    this.endingSeen = false,
    Map<String, num>? records,
    Map<String, dynamic>? data,
    Map<int, int>? masterGoals,
    Map<int, int>? masterSecrets,
    this.masterSeen = false,
    Map<int, List<int>>? boards,
  }) : goals = goals ?? {},
       secrets = secrets ?? {},
       records = records ?? {},
       data = data ?? {},
       masterGoals = masterGoals ?? {},
       masterSecrets = masterSecrets ?? {},
       boards = boards ?? {};

  factory CampaignState.fromJson(Map<String, dynamic> j) {
    Map<int, int> ints(String key) =>
        (j[key] as Map<String, dynamic>? ?? {}).map((k, v) => MapEntry(int.parse(k), (v as num).toInt()));
    return CampaignState(
      goals: ints('goals'),
      secrets: ints('secrets'),
      introSeen: j['intro'] as bool? ?? false,
      endingSeen: j['ending'] as bool? ?? false,
      records: (j['records'] as Map<String, dynamic>? ?? {}).map((k, v) => MapEntry(k, v as num)),
      data: Map<String, dynamic>.of(j['data'] as Map<String, dynamic>? ?? {}),
      masterGoals: ints('mGoals'),
      masterSecrets: ints('mSecrets'),
      masterSeen: j['mEnding'] as bool? ?? false,
      boards: (j['boards'] as Map<String, dynamic>? ?? {}).map(
        (k, v) => MapEntry(int.parse(k), [for (final t in v as List<dynamic>) (t as num).toInt()]),
      ),
    );
  }

  /// Stage to star bits earned over all runs: 1 cleared, 2 every secret, 4
  /// the stage's challenge.
  final Map<int, int> goals;

  /// Stage to a bit per secret found.
  final Map<int, int> secrets;
  bool introSeen;

  /// The final boss is beaten and the ending was shown; opens the post-game.
  bool endingSeen;

  /// Best results outside the stages: post-game stages, scores, laps.
  final Map<String, num> records;

  /// Whatever only this game needs, e.g. items or a party. Plain JSON.
  final Map<String, dynamic> data;

  /// The same as [goals] and [secrets] for the Master Quest.
  final Map<int, int> masterGoals;
  final Map<int, int> masterSecrets;
  bool masterSeen;

  /// The best times of every stage in time trials, in milliseconds, best first.
  final Map<int, List<int>> boards;

  int goal(int stage) => goals[stage] ?? 0;
  int secret(int stage) => secrets[stage] ?? 0;

  Map<String, dynamic> toJson() => {
    'goals': goals.map((k, v) => MapEntry('$k', v)),
    'secrets': secrets.map((k, v) => MapEntry('$k', v)),
    'intro': introSeen,
    'ending': endingSeen,
    'records': records,
    'data': data,
    if (masterGoals.isNotEmpty) 'mGoals': masterGoals.map((k, v) => MapEntry('$k', v)),
    if (masterSecrets.isNotEmpty) 'mSecrets': masterSecrets.map((k, v) => MapEntry('$k', v)),
    if (masterSeen) 'mEnding': true,
    if (boards.isNotEmpty) 'boards': boards.map((k, v) => MapEntry('$k', v)),
  };
}
