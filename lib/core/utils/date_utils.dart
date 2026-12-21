/// Local-date helpers. Dates are stored as `yyyymmdd` ints.
int dateKey(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

DateTime fromDateKey(int key) => DateTime(key ~/ 10000, (key ~/ 100) % 100, key % 100);

int daysBetween(int fromKey, int toKey) {
  final a = fromDateKey(fromKey);
  final b = fromDateKey(toKey);
  // Use UTC to avoid DST off-by-one.
  return DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
}

/// ISO-8601 week identifier `yyyyww` (Monday-based).
int isoWeekKey(DateTime d) {
  final date = DateTime.utc(d.year, d.month, d.day);
  final thursday = date.add(Duration(days: 4 - date.weekday));
  final firstThursday = DateTime.utc(thursday.year, 1, 4);
  final weekOne = firstThursday.subtract(Duration(days: firstThursday.weekday - 1));
  final week = thursday.difference(weekOne).inDays ~/ 7 + 1;
  return thursday.year * 100 + week;
}

String formatDuration(Duration d) {
  final m = d.inMinutes;
  final s = d.inSeconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}
