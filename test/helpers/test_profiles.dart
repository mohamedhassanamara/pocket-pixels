import 'package:pocket_pixels/progress/models.dart';
import 'package:pocket_pixels/progress/player_profile.dart';

/// A profile with large numbers everywhere, to catch overflows.
PlayerProfile richProfile() => PlayerProfile(
  xp: 999999,
  coins: 99999,
  streak: StreakState(current: 365, best: 365, lastDateKey: 20261220),
  adventureGift: 1500,
);
