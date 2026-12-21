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
  }) : goals = goals ?? {},
       secrets = secrets ?? {},
       records = records ?? {},
       data = data ?? {};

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

  int goal(int stage) => goals[stage] ?? 0;
  int secret(int stage) => secrets[stage] ?? 0;

  Map<String, dynamic> toJson() => {
    'goals': goals.map((k, v) => MapEntry('$k', v)),
    'secrets': secrets.map((k, v) => MapEntry('$k', v)),
    'intro': introSeen,
    'ending': endingSeen,
    'records': records,
    'data': data,
  };
}
