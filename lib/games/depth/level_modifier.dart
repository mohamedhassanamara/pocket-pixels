import 'package:pocket_pixels/core/difficulty.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';

/// A twist on a level. The shell lays view modifiers over the game, the
/// generator reads rule modifiers, and result modifiers change the reward.
enum LevelModifier {
  // View.
  mirror('MIRROR', 'Left and right are swapped', P.blue),
  upsideDown('UPSIDE DOWN', 'The board stands on its head', P.blue),
  fog('FOG', 'Clouds drift over the board', P.grey),
  negative('NEGATIVE', 'Light and dark trade places', P.lilac),
  sway('SWAY', 'The board will not hold still', P.teal),

  // Rule.
  swift('SWIFT', 'Less time to look and answer', P.orange),
  decoys('DECOYS', 'More things that distract', P.orange),
  marathon('MARATHON', 'A longer level', P.orange),

  // Result.
  sharp('SHARP', 'Anything short of three stars earns one', P.red),
  bonus('TIME BONUS', 'Extra points for speed', P.yellow),

  // Calm.
  dawn('DAWN', 'Warm morning light', P.sand),
  dusk('DUSK', 'Soft evening light', P.pink),
  moonlight('MOONLIGHT', 'Cool night light', P.blue),
  rain('RAIN', 'A little rain', P.teal),
  snow('SNOW', 'A little snow', P.white),
  hush('HUSH', 'Slower, quieter music', P.lilac);

  LevelModifier(this.label, this.text, this.color);

  final String label;
  final String text;

  /// Palette index of its badge.
  final int color;

  bool get isLight => this == dawn || this == dusk || this == moonlight;
  bool get isWeather => this == rain || this == snow;

  /// Whether both can be on at once.
  bool fits(LevelModifier other) =>
      this != other &&
      !(isLight && other.isLight) &&
      !(isWeather && other.isWeather) &&
      !{this, other}.containsAll(const [mirror, upsideDown]) &&
      !{this, other}.containsAll(const [fog, sway]);

  /// The set of the Calm games: only light, weather and mood.
  static const List<LevelModifier> gentle = [dawn, dusk, moonlight, rain, snow, hush];
}

/// First World (0-based) with modifiers.
const int kModifiersFromWorld = 3;

abstract final class ModifierPicker {
  /// [count] modifiers out of [pool] that go together, drawn by [seed].
  static List<LevelModifier> draw(List<LevelModifier> pool, int seed, int count) {
    final order = [...pool];
    SeededRng(seed ^ 0x3C6EF3).shuffle(order);
    final out = <LevelModifier>[];
    for (final m in order) {
      if (out.length < count && out.every(m.fits)) out.add(m);
    }
    return out;
  }

  /// None before World 4 and on breathers. Then one on about two of three
  /// levels, two at every Gate and more often in the last Worlds.
  static List<LevelModifier> forLevel(List<LevelModifier> pool, int levelIndex, int seed) {
    final world = levelIndex ~/ kWorldLevels;
    if (world < kModifiersFromWorld || isBreatherLevel(levelIndex)) return const [];
    if (isGateLevel(levelIndex)) return draw(pool, seed, 2);
    final roll = SeededRng(seed ^ 0x1F83D9).nextDouble();
    final two = 0.08 * (world - kModifiersFromWorld);
    return draw(pool, seed, roll < two ? 2 : (roll < two + 0.55 ? 1 : 0));
  }
}
