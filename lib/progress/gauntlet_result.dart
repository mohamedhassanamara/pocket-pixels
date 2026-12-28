/// The best run through the gauntlet of one week.
class GauntletResult {
  GauntletResult({this.points = 0, this.stars = 0, this.runs = 0});

  factory GauntletResult.fromJson(Map<String, dynamic> j) => GauntletResult(
    points: (j['p'] as num?)?.toInt() ?? 0,
    stars: (j['s'] as num?)?.toInt() ?? 0,
    runs: (j['r'] as num?)?.toInt() ?? 0,
  );

  int points;
  int stars;
  int runs;

  Map<String, dynamic> toJson() => {'p': points, 's': stars, 'r': runs};
}
