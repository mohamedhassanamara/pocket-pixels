import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/audio/synth.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/core/pixel/sprites.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/games/depth/map_sprites.dart';
import 'package:pocket_pixels/games/depth/modifier_sprites.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/meta/pets.dart';

final _valid = RegExp(r'^[0-9a-fA-F.]*$');

void _check(Sprite s, String name) {
  expect(s, isNotEmpty, reason: name);
  final w = s.first.length;
  for (final row in s) {
    expect(row.length, w, reason: '$name rows must be equal width');
    expect(_valid.hasMatch(row), isTrue, reason: '$name has invalid chars: $row');
  }
}

void main() {
  test('all sprites are rectangular with valid palette chars', () {
    for (final (i, s) in Sprites.all.indexed) {
      _check(s, 'Sprites.all[$i]');
    }
    for (final (i, s) in Sprites.moods.indexed) {
      _check(s, 'mood $i');
    }
    for (final (i, s) in Symbols.masks.indexed) {
      _check(s, 'symbol $i');
      expect(s.length, 8);
      expect(s.first.length, 8);
    }
    for (final (i, s) in [...ModifierSprites.all, ...MapSprites.all].indexed) {
      _check(s, 'depth sprite $i');
    }
    for (final p in Pets.all) {
      for (final f in p.frames) {
        _check(f, 'pet ${p.id}');
      }
    }
    for (final g in gameRegistry) {
      _check(g.iconSprite, '${g.id} icon');
      for (final (i, s) in g.sprites.indexed) {
        _check(s, '${g.id} sprite $i');
      }
    }
  });

  test('symbol masks are pairwise distinct', () {
    final keys = Symbols.masks.map((m) => m.join()).toSet();
    expect(keys.length, Symbols.count);
  });

  test('atlas renders and caches images', () {
    final img = SpriteAtlas.instance.image(Sprites.heart);
    expect(img.width, 7);
    expect(img.height, 6);
    expect(identical(SpriteAtlas.instance.image(Sprites.heart), img), isTrue);
  });

  test('synth produces valid WAV for every SFX', () {
    final bank = buildSfxBank();
    expect(bank.keys, containsAll(Sfx.values));
    for (final bytes in bank.values) {
      expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WAVE');
      expect(bytes.length, greaterThan(44));
    }
    final samples = const Synth().render([const Note(freq: 440, ms: 100)]);
    expect(samples.length, closeTo(2205, 2));
    expect(samples.every((s) => s.abs() <= 1), isTrue);
  });
}
