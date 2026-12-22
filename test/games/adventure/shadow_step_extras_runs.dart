import 'shadow_step_extras_bot.dart';

/// The runs behind the gold times, stage by stage: whether the bot also runs in
/// the hall of a boss, and where it leaves its way for a moment to shake off a
/// guard. `rehearse` finds such detours.
const List<({bool quick, List<Detour> detours})> kGoldRuns = [
  (quick: true, detours: [Detour(151, 10, 1, 0), Detour(436, 10, 0, -1)]),
  (quick: true, detours: [Detour(1087, 10, -1, 0)]),
  (quick: true, detours: [Detour(259, 10, -1, 0)]),
  (quick: true, detours: []),
  (quick: true, detours: [Detour(151, 10, 1, 0)]),
  (quick: true, detours: [Detour(54, 10, 1, 0)]),
  (quick: true, detours: []),
  (quick: true, detours: [Detour(1213, 20, 0, 1), Detour(1447, 10, 1, 0)]),
  (quick: true, detours: []),
  (quick: true, detours: []),
  (quick: true, detours: []),
  (quick: true, detours: [Detour(569, 10, -1, 0)]),
  (quick: true, detours: [Detour(1446, 60, 1, 1)]),
  (quick: true, detours: []),
  (quick: true, detours: []),
  (quick: true, detours: [Detour(945, 10, 1, 0)]),
  (quick: true, detours: [Detour(180, 20, 1, 1), Detour(1217, 60, -1, -1)]),
  (quick: true, detours: [Detour(686, 10, 0, 1), Detour(1447, 10, -1, 0)]),
  (quick: true, detours: []),
  (quick: true, detours: []),
  (quick: true, detours: [Detour(230, 10, 1, 0)]),
  (quick: true, detours: [Detour(365, 10, 1, 0), Detour(1217, 60, -1, -1)]),
  (quick: true, detours: [Detour(179, 10, 1, -1)]),
  (quick: true, detours: []),
  (quick: false, detours: [Detour(1112, 20, 1, 1), Detour(1571, 10, 1, 1), Detour(1949, 10, 0, 0)]),
  (quick: true, detours: [Detour(536, 36, 1, 1)]),
  (quick: true, detours: [Detour(763, 10, 1, 0)]),
  (quick: true, detours: [Detour(895, 10, -1, 0)]),
  (quick: true, detours: [Detour(1584, 60, 0, 1)]),
  (quick: true, detours: [Detour(318, 10, -1, 0)]),
];
