import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pocket_pixels/adventure/hero/gear.dart';
import 'package:pocket_pixels/adventure/hero/hero_look.dart';
import 'package:pocket_pixels/adventure/hero/hero_models.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';

/// What an Adventure game may know about the hero while a level runs.
class HeroContext {
  HeroContext(HeroState hero, {bool Function()? onUsePotion})
    : name = hero.name,
      cls = hero.cls,
      level = hero.level,
      stats = hero.stats,
      look = HeroLook.of(hero),
      potions = hero.potions,
      _usePotion = onUsePotion;

  /// A level 1 hero with starter gear, for tests and balance checks.
  factory HeroContext.starter([HeroClass cls = HeroClass.knight]) => HeroContext(HeroState(cls: cls));

  final String name;
  final HeroClass cls;
  final int level;
  final HeroStats stats;
  final HeroLook look;

  /// Potions left. Updated by [usePotion].
  int potions;

  final bool Function()? _usePotion;

  /// Spends one potion. Returns false when there are none.
  bool usePotion() {
    if (potions <= 0) return false;
    if (_usePotion != null && !_usePotion()) return false;
    potions--;
    return true;
  }
}

final heroServiceProvider = Provider<HeroService>(HeroService.new);

/// Changes to the saved hero made outside of level results.
class HeroService {
  HeroService(this._ref);

  final Ref _ref;

  ProgressController get _ctrl => _ref.read(progressProvider.notifier);
  HeroState get _hero => _ref.read(progressProvider).hero;

  HeroContext context() => HeroContext(_hero, onUsePotion: usePotion);

  bool usePotion() {
    if (_hero.potions <= 0) return false;
    _ctrl.update((p) => p.hero.potions--);
    return true;
  }

  void chooseClass(HeroClass cls) => _ctrl.update(
    (p) => p.hero
      ..cls = cls
      ..chosen = true,
  );

  void rename(String name) {
    final clean = name.trim();
    if (clean.isEmpty) return;
    _ctrl.update(
      (p) => p.hero.name = clean.length > HeroState.maxNameLength ? clean.substring(0, HeroState.maxNameLength) : clean,
    );
  }

  void equip(String gearId) {
    final item = Gear.byId(gearId);
    if (item == null || !_hero.gear.containsKey(gearId)) return;
    _ctrl.update((p) => p.hero.equipped[item.slot] = gearId);
  }

  bool buyPotion() {
    if (_hero.gold < HeroMath.potionPrice || _hero.potions >= HeroState.maxPotions) return false;
    _ctrl.update(
      (p) => p.hero
        ..gold -= HeroMath.potionPrice
        ..potions += 1,
    );
    return true;
  }

  bool upgrade(String gearId) {
    final current = _hero.gear[gearId];
    if (current == null || current >= Gear.maxUpgrade) return false;
    final price = HeroMath.upgradePrice(current);
    if (_hero.gold < price) return false;
    _ctrl.updateAndCheck((p) {
      p.hero
        ..gold -= price
        ..gear[gearId] = current + 1;
    });
    return true;
  }

  bool buyGear(String gearId) {
    final item = Gear.byId(gearId);
    if (item == null || item.price == 0 || _hero.gear.containsKey(gearId) || _hero.gold < item.price) return false;
    _ctrl.updateAndCheck((p) {
      p.hero
        ..gold -= item.price
        ..gear[gearId] = 0;
    });
    return true;
  }

  bool buySkin(String id) {
    final skin = HeroSkins.byId(id);
    if (skin.price == 0 || _hero.skins.contains(id) || _hero.gold < skin.price) return false;
    _ctrl.update((p) {
      p.hero
        ..gold -= skin.price
        ..skins.add(id)
        ..skin = id;
    });
    return true;
  }

  void wearSkin(String id) {
    if (!_hero.skins.contains(id)) return;
    _ctrl.update((p) => p.hero.skin = id);
  }
}
