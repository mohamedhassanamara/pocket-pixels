import 'package:pocket_pixels/core/utils/date_utils.dart';
import 'package:pocket_pixels/progress/models.dart';

/// Streak rules: a day counts when at least one level is completed. Missing
/// exactly one day is forgiven by a freeze, at most once per ISO week.
abstract final class StreakLogic {
  /// Records a completed level on [today]. Returns true if a freeze was spent.
  static bool registerPlay(StreakState s, DateTime today) {
    final key = dateKey(today);
    if (s.lastDateKey == key) return false;
    var usedFreeze = false;
    if (s.lastDateKey == 0) {
      s.current = 1;
    } else {
      final gap = daysBetween(s.lastDateKey, key);
      if (gap == 1) {
        s.current += 1;
      } else if (gap == 2 && canFreeze(s, today)) {
        s.current += 1;
        s.freezeWeekKey = isoWeekKey(today);
        usedFreeze = true;
      } else {
        s.current = 1;
      }
    }
    s
      ..lastDateKey = key
      ..best = s.current > s.best ? s.current : s.best;
    return usedFreeze;
  }

  static bool canFreeze(StreakState s, DateTime today) => s.freezeWeekKey != isoWeekKey(today);

  /// The streak as it stands on [today] (0 if it has lapsed).
  static int displayed(StreakState s, DateTime today) {
    if (s.lastDateKey == 0) return 0;
    final gap = daysBetween(s.lastDateKey, dateKey(today));
    if (gap <= 1) return s.current;
    if (gap == 2 && canFreeze(s, today)) return s.current;
    return 0;
  }

  /// Whether today already counts toward the streak.
  static bool playedToday(StreakState s, DateTime today) => s.lastDateKey == dateKey(today);
}
