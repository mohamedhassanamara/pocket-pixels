import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/adventure/hero/gear.dart';
import 'package:pocket_pixels/adventure/hero/hero_context.dart';
import 'package:pocket_pixels/adventure/hero/hero_look.dart';
import 'package:pocket_pixels/adventure/hero/hero_models.dart';
import 'package:pocket_pixels/progress/player_profile.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';

void main() {
  test('level curve is consistent', () {
    expect(HeroMath.levelForXp(0), 1);
    for (var l = 2; l <= HeroMath.maxLevel; l++) {
      expect(HeroMath.levelForXp(HeroMath.xpForLevel(l) - 1), l - 1);
      expect(HeroMath.levelForXp(HeroMath.xpForLevel(l)), l);
    }
    expect(HeroMath.levelForXp(1 << 30), HeroMath.maxLevel);
    expect(HeroMath.levelProgress(1 << 30), 1);
  });

  test('stats are base + growth + gear + upgrades', () {
    final h = HeroState();
    expect(h.stats.toString(), 'HP 14 ATK 5 DEF 4 SPD 3');
    h.gear['copper_sword'] = 2;
    h.equipped[GearSlot.weapon] = 'copper_sword';
    expect(h.stats.atk, 4 + 2 + 2);
    h.gear['ruby_amulet'] = 1;
    h.equipped[GearSlot.charm] = 'ruby_amulet';
    expect(h.stats.hp, 12 + 4 + 2);
    h.xp = HeroMath.xpForLevel(13);
    expect(h.stats.hp, 18 + 12);
    expect(h.stats.atk, 8 + 4);
    expect(h.stats.def, 4 + 3);
    expect(h.stats.spd, 3 + 2);
  });

  test('about 30 gear pieces, all obtainable, no duplicate drops', () {
    expect(Gear.all.length, inInclusiveRange(28, 34));
    expect(Gear.all.map((g) => g.id).toSet(), hasLength(Gear.all.length));
    final drops = Gear.allDrops.toList();
    expect(drops.toSet(), hasLength(drops.length));
    const story = ['blossom_staff', 'tide_robe', 'ember_mail', 'frost_blade', 'star_robe', 'crown_ring'];
    for (final g in Gear.all) {
      expect(
        Gear.starterIds.contains(g.id) || drops.contains(g.id) || g.price > 0 || story.contains(g.id),
        isTrue,
        reason: '${g.id} cannot be found',
      );
    }
    for (final d in drops) {
      expect(Gear.byId(d), isNotNull, reason: d);
    }
  });

  test('every class and gear gives valid hero sprites', () {
    for (final cls in HeroClass.values) {
      for (final g in Gear.all) {
        final h = HeroState(cls: cls)
          ..gear[g.id] = 0
          ..equipped[g.slot] = g.id;
        final look = HeroLook.of(h);
        for (final s in [look.idle, look.walk, look.idleLeft, look.walkLeft]) {
          expect(s, hasLength(16));
          expect(s.every((r) => RegExp(r'^[0-9a-f.]{16}$').hasMatch(r)), isTrue, reason: '${cls.name} ${g.id}');
        }
      }
    }
  });

  group('camp', () {
    late ProviderContainer c;
    late HeroService service;
    HeroState hero() => c.read(progressProvider).hero;

    void open(HeroState h) {
      c = ProviderContainer(overrides: [initialProfileProvider.overrideWithValue(PlayerProfile(hero: h))]);
      addTearDown(c.dispose);
      service = c.read(heroServiceProvider);
    }

    test('buying needs gold and stops at the limits', () {
      open(HeroState(gold: 40, potions: HeroState.maxPotions - 1));
      expect(service.buyPotion(), isTrue);
      expect(service.buyPotion(), isFalse, reason: 'bag is full');
      expect(hero().gold, 25);
      expect(service.upgrade('twig'), isFalse, reason: 'too expensive');
      expect(service.buyGear('copper_sword'), isFalse, reason: 'not for sale');
      expect(hero().gold, 25);
    });

    test('upgrades cost more each time and end at the maximum', () {
      open(HeroState(gold: 1000));
      final before = hero().stats.atk;
      for (var i = 0; i < Gear.maxUpgrade; i++) {
        expect(service.upgrade('twig'), isTrue);
      }
      expect(service.upgrade('twig'), isFalse);
      expect(hero().gold, 1000 - 40 - 80 - 120);
      expect(hero().stats.atk, before + Gear.maxUpgrade);
    });

    test('names are trimmed and shortened; blank names are ignored', () {
      open(HeroState());
      service.rename('  Bartholomew ');
      expect(hero().name, 'Bartholo');
      service.rename('   ');
      expect(hero().name, 'Bartholo');
    });

    test('potions can never go negative', () {
      open(HeroState());
      final ctx = service.context();
      expect(ctx.usePotion(), isTrue);
      expect(ctx.usePotion(), isFalse);
      expect(hero().potions, 0);
    });
  });
}
