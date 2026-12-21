import 'dart:math' as math;

import 'package:pocket_pixels/adventure/hero/hero_models.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/boss_duel/boss_data.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// What the hero is doing. [center] is the resting place.
enum Stance { center, left, right, air }

enum Attack {
  left('L', {Stance.right}),
  right('R', {Stance.left}),
  sweep('S', {Stance.air}),
  drop('D', {Stance.left, Stance.right}),
  pincer('P', {Stance.center, Stance.air});

  Attack(this.code, this.safe);

  final String code;

  /// Stances this attack misses.
  final Set<Stance> safe;

  /// Whether this attack covers the lane (0 left, 1 middle, 2 right).
  bool hitsLane(int lane) => switch (this) {
    Attack.left => lane <= 1,
    Attack.right => lane >= 1,
    Attack.sweep => true,
    Attack.drop => lane == 1,
    Attack.pincer => lane != 1,
  };

  static Attack parse(String code) => values.firstWhere((a) => a.code == code);
}

enum DuelMode { intro, gap, tell, open, roar, won, lost }

/// Which boss a level uses and how hard it is.
class DuelSpec {
  const DuelSpec(this.bossIndex, this.tier, {this.hints = false});

  factory DuelSpec.of(LevelConfig config) {
    final level = math.max(0, config.levelIndex);
    final mission = config.mission;
    final last = BossData.all.length - 1;
    return DuelSpec(
      (mission?['boss'] ?? level % BossData.chapterStart).clamp(0, last),
      (mission?['tier'] ?? level ~/ BossData.chapterStart).clamp(0, 2),
      hints: mission == null && level < 3,
    );
  }

  final int bossIndex;
  final int tier;

  /// Light up the buttons that dodge the coming attack.
  final bool hints;

  BossData get boss => BossData.all[bossIndex];
}

/// The whole fight. Pure Dart, no allocations in [step].
class Duel {
  Duel(this.spec, this.stats, {required int seed})
    : boss = spec.boss,
      _rng = SeededRng(seed),
      maxHp = stats.hp,
      hp = stats.hp,
      bossMaxHp = (spec.boss.hp * _hpScale[spec.tier]).round() {
    bossHp = bossMaxHp;
    _patterns = [
      for (final phase in boss.patterns)
        [
          for (final p in phase) [for (final c in p.split('')) Attack.parse(c)],
        ],
    ];
  }

  static const _hpScale = [1.4, 1.8, 2.2];
  static const _tellScale = [1.0, 0.85, 0.73];
  static const _phaseTell = [1.0, 0.9, 0.8];
  static const _openScale = [1.0, 0.9, 0.8];

  static const introTime = 1.8;
  static const restTime = 0.55;
  static const roarTime = 1.1;

  /// No attack ever gives less warning than this.
  static const minTell = 0.42;

  /// How long a dodge lasts. With tells under [maxTell] a dodge made 0.2 s
  /// or more into the tell always still counts when the hit lands.
  static const dodgeTime = 0.72;
  static const maxTell = 0.9;

  /// A dodge can be swapped for another one after this long.
  static const dodgeCommit = 0.12;
  static const perfectWindow = 0.22;
  static const timeLimit = 270.0;
  static const double _sub = 1 / 120;

  final DuelSpec spec;
  final BossData boss;
  final HeroStats stats;
  final SeededRng _rng;
  late final List<List<List<Attack>>> _patterns;

  final int maxHp;
  final int bossMaxHp;
  int hp;
  late int bossHp;

  DuelMode mode = DuelMode.intro;
  double modeTime = 0;
  double modeLength = introTime;
  int phase = 0;
  double elapsed = 0;

  List<Attack> _pattern = const [];
  int _patternIndex = -1;
  int _step = 0;

  Stance stance = Stance.center;
  double stanceTime = 0;
  double stanceLeft = 0;
  double strikeLeft = 0;
  bool _strikeQueued = false;

  /// Seconds since the last impact, for the renderer.
  double sinceImpact = 9;
  Attack? lastAttack;

  int hits = 0;
  int dodges = 0;
  int perfects = 0;
  int strikes = 0;
  int potionsUsed = 0;

  // Events since the last clearEvents(), read by the view.
  bool evTell = false;
  bool evHurt = false;
  bool evDodged = false;
  bool evPerfect = false;
  bool evOpen = false;
  bool evPhase = false;
  int evDamage = 0;
  bool evClonk = false;

  bool get over => mode == DuelMode.won || mode == DuelMode.lost;
  double get modeProgress => (modeTime / modeLength).clamp(0.0, 1.0);

  /// The attack being shown, or null.
  Attack? get attack => mode == DuelMode.tell ? _pattern[_step] : null;

  static double tellFor(BossData boss, int tier, int phase) =>
      (boss.tell * _tellScale[tier] * _phaseTell[phase]).clamp(minTell, maxTell);

  double get openingLength => boss.opening * _openScale[spec.tier] + math.min(stats.spd, 10) * 0.02;

  /// Big stats count for less, so late gear helps without ending the fun.
  static int strikeDamage(HeroStats s) => (2 + 0.6 * math.min(s.atk, 8) + 0.25 * math.max(0, s.atk - 8)).round();

  static int hurtDamage(HeroStats s, int tier) => 4 + tier - math.min(3, (s.def * 0.34).round());

  double get strikeTime => 0.36 - math.min(stats.spd, 10) * 0.008;

  int get potionHeal => (maxHp / 2).ceil();

  void clearEvents() {
    evTell = evHurt = evDodged = evPerfect = evOpen = evPhase = evClonk = false;
    evDamage = 0;
  }

  /// Dodges to a side or jumps. Returns whether it started.
  bool dodge(Stance to) {
    if (over || to == Stance.center) return false;
    if (stance != Stance.center && stanceTime < dodgeCommit) return false;
    if (stance == to) return false;
    stance = to;
    stanceTime = 0;
    stanceLeft = dodgeTime;
    strikeLeft = 0;
    _strikeQueued = false;
    return true;
  }

  /// Swings at the boss. Only hurts while it is dizzy.
  void strike() {
    if (over || mode == DuelMode.intro) return;
    if (strikeLeft > 0 || stance != Stance.center) {
      if (mode == DuelMode.open) _strikeQueued = true;
      return;
    }
    _swing();
  }

  void _swing() {
    strikeLeft = strikeTime;
    _strikeQueued = false;
    if (mode != DuelMode.open) {
      evClonk = true;
      return;
    }
    strikes++;
    final dmg = strikeDamage(stats);
    evDamage += dmg;
    bossHp = math.max(0, bossHp - dmg);
    if (bossHp == 0) {
      _enter(DuelMode.won, 1);
    } else if (phase < 2 && bossHp * 3 <= bossMaxHp * (2 - phase)) {
      phase++;
      evPhase = true;
      _enter(DuelMode.roar, roarTime);
    }
  }

  bool get canDrink => !over && hp < maxHp;

  void drink() {
    if (!canDrink) return;
    hp = math.min(maxHp, hp + potionHeal);
    potionsUsed++;
  }

  void _enter(DuelMode m, double length) {
    mode = m;
    modeTime = 0;
    modeLength = length;
  }

  void step(double dt) {
    var left = dt;
    while (left > 1e-9 && !over) {
      final s = math.min(left, _sub);
      left -= s;
      _tick(s);
    }
  }

  void _tick(double dt) {
    elapsed += dt;
    modeTime += dt;
    sinceImpact += dt;
    if (strikeLeft > 0) strikeLeft -= dt;
    if (stance != Stance.center) {
      stanceTime += dt;
      stanceLeft -= dt;
      if (stanceLeft <= 0) stance = Stance.center;
    }
    if (_strikeQueued && strikeLeft <= 0 && stance == Stance.center && mode == DuelMode.open) _swing();
    if (elapsed >= timeLimit && !over) {
      _enter(DuelMode.lost, 1);
      return;
    }
    if (over || modeTime < modeLength) return;
    switch (mode) {
      case DuelMode.intro || DuelMode.roar || DuelMode.open:
        _strikeQueued = false;
        _nextPattern();
        _enter(DuelMode.gap, restTime);
      case DuelMode.gap:
        evTell = true;
        _enter(DuelMode.tell, tellFor(boss, spec.tier, phase));
      case DuelMode.tell:
        _impact();
      case DuelMode.won || DuelMode.lost:
        break;
    }
  }

  void _nextPattern() {
    final options = _patterns[phase];
    var i = _rng.nextInt(options.length);
    if (i == _patternIndex) i = (i + 1) % options.length;
    _patternIndex = i;
    _pattern = options[i];
    _step = 0;
  }

  void _impact() {
    final a = _pattern[_step];
    lastAttack = a;
    sinceImpact = 0;
    if (a.safe.contains(stance)) {
      dodges++;
      evDodged = true;
      if (stance != Stance.center && stanceTime <= perfectWindow) {
        perfects++;
        evPerfect = true;
      }
      // Hurry back so the next move starts from the middle.
      stanceLeft = math.min(stanceLeft, 0.14);
    } else {
      hits++;
      evHurt = true;
      stance = Stance.center;
      strikeLeft = 0.2;
      hp = math.max(0, hp - hurtDamage(stats, spec.tier));
      if (hp == 0) {
        _enter(DuelMode.lost, 1);
        return;
      }
    }
    _step++;
    if (_step < _pattern.length) {
      _enter(DuelMode.gap, boss.gap);
    } else {
      evOpen = true;
      _enter(DuelMode.open, openingLength);
    }
  }

  int get stars => mode != DuelMode.won ? 0 : starsLowerBetter(hits, 1, 3);

  int get score => mode != DuelMode.won
      ? (bossMaxHp - bossHp)
      : math.max(100, 500 + spec.tier * 200 + perfects * 20 + math.max(0, 180 - elapsed.round()) * 2 - hits * 50);
}
